extends Control
const Art=preload("res://godot/sketch/skin.gd")
const Catalog=preload("res://godot/gameplay/species_catalog.gd")
const Pots=preload("res://godot/gameplay/pot_catalog.gd")
var host
var tab: String="seed"
var selected: String=""
var content: Control
var detail: Control
var tabs: Dictionary={}
var tiles: Array[Button]=[]
var buy_button: Button
var status: Label
var arrival_status: Label
var requirement_note: Label

func _ready() -> void:
	size=Vector2(1280,720)
	var dim:=ColorRect.new()
	dim.size=size
	dim.color=Color(0.12,0.1,0.16,0.5)
	add_child(dim)
	Art.image(self,"ui/panels/Parchment_Panel.png",Rect2(120,42,1040,650))
	Art.label(self,"The Greenhouse Shop",Rect2(218,125,790,30),25,true,true)
	Art.button(self,"×",Rect2(1062,115,38,38),func():hide())
	for i in range(3):
		var key: String=["seed","rescue","supplies"][i]
		var name: String=["Seeds","Rescue","Supplies"][i]
		var b:=Art.button(self,name,Rect2(225+i*190,165,178,44),open.bind(key),"ui/icons/Icon_"+name+".png")
		b.toggle_mode=true
		tabs[key]=b
	content=Control.new();add_child(content)
	detail=Control.new();add_child(detail)
	status=Art.label(self,"",Rect2(229,557,545,26),15,false,true)
	status.name="ShopBalance"
	arrival_status=Art.label(self,"",Rect2(229,584,545,24),14,false,true)
	arrival_status.name="ShopArrivals"
	hide()

func open(category: String="seed", item: String="") -> void:
	tab=category
	selected=item
	show()
	rebuild()

func rebuild() -> void:
	for child in content.get_children():child.queue_free()
	tiles.clear()
	for key in tabs:tabs[key].set_pressed_no_signal(key==tab)
	var items: Array=[]
	if tab=="seed":items=Catalog.IDS.duplicate()
	elif tab=="rescue":
		for offer in host.game.shop.offers:items.append(offer.id)
	else:items=["clay","ceramic","moss","rear_table"]
	if not selected in items:selected=items[0]
	for i in range(items.size()):
		var item: String=items[i]
		var col:=i%4
		var row:=i/4
		var rect:=Rect2(221+col*139,225+row*159,131,148)
		if tab=="rescue":rect=Rect2(225+i*177,247,165,211)
		var card:=Button.new()
		card.position=rect.position;card.size=rect.size
		card.add_theme_stylebox_override("normal",Art.box(Color("e6e9c8") if selected==item else Color("fff1d7c0"),Color("8f9c69") if selected==item else Color("c6ad8e")))
		card.add_theme_stylebox_override("hover",Art.box(Color("f6f3c9")))
		card.add_theme_stylebox_override("pressed",Art.box(Color("dce2b5")))
		card.add_theme_stylebox_override("focus",Art.box(Color("efe3b544")))
		card.pressed.connect(func():selected=item;rebuild())
		content.add_child(card);tiles.append(card)
		var data:=_item_data(item)
		var name: String=data.name
		var thumb_rect:=Rect2(22,8,rect.size.x-44,75 if tab!="rescue" else 122)
		if data.has("species"):
			Art.thumbnail(card,data.species,"growing" if tab=="rescue" else "mature",thumb_rect)
		else:
			var art:=Art.cropped(card,data.art,Rect2(18,14,rect.size.x-36,72))
			art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var y:=81 if tab!="rescue" else 133
		var title:=Art.label(card,name,Rect2(5,y,rect.size.x-10,36),14,true,true)
		title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var caption: String="%d Coins" % data.price
		if data.get("locked",false):caption="Rep %d" % data.species.unlock_reputation
		elif data.get("sold",false):caption="Sold Out"
		Art.label(card,caption,Rect2(4,y+39,rect.size.x-8,24),14,false,true)
		card.tooltip_text=name+" · "+caption
	status.text="Coins %d  ·  Reputation %d" % [host.game.economy.coins,host.game.economy.reputation]
	arrival_status.visible=tab=="rescue"
	arrival_status.text="New arrivals · Day %02d" % host.game.shop.next_refresh_day()
	if host.game.aid_available():
		Art.button(content,"Free starter",Rect2(815,170,195,34),func():host._begin_purchase("aid","dewdrop_fern"))
	_build_detail()

func _item_data(item: String) -> Dictionary:
	if tab=="supplies":
		if item=="rear_table":return {"name":"Rear Plant Slots","price":110,"art":"environment/rev050/arcane_upper.png","sold":host.game.inventory.shelf_owned}
		return {"name":item.capitalize()+" Pot","price":Pots.DATA[item].price,"art":"pots/"+item.capitalize()+"_Pot.png"}
	var offer: Dictionary=host.game.shop.find_offer(item) if tab=="rescue" else {}
	var species=Catalog.get_species(offer.species_id if tab=="rescue" else item)
	return {"name":species.display_name,"species":species,"price":species.rescue_price if tab=="rescue" else species.seed_price,"locked":host.game.economy.reputation<species.unlock_reputation,"sold":offer.get("sold",false),"offer":offer}

func _build_detail() -> void:
	for child in detail.get_children():child.queue_free()
	var data:=_item_data(selected)
	var x:=808
	var heading:=Art.label(detail,data.name,Rect2(x,238,245,58),22,true,true)
	heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var lines: Array[String]=[]
	if tab=="supplies":
		if selected=="rear_table":
			lines=["+3 plant slots · 7 total","Indirect / Shade / Sunny","One-time upgrade"]
		else:
			lines=["Available: %d" % host.game.inventory.pots[selected],"−%d Water / day" % Pots.DATA[selected].loss,"Cosmetic · no care bonus" if selected=="ceramic" else "No instant stat bonus"]
	else:
		var s=data.species
		lines=[s.rarity,"Water %d–%d%%" % [s.water_min,s.water_max]," / ".join(s.ideal_lights),"%d healthy days to mature" % s.healthy_days_to_mature]
		if tab=="rescue":
			lines.append("Health %d%%" % data.offer.health)
			lines.append({"dehydrated":"Needs Water","overwatered":"Too Wet","light_stress":"Wrong Light"}[data.offer.problem])
	for i in range(lines.size()):Art.label(detail,lines[i],Rect2(x-2,302+i*28,249,27),15,false,true)
	var reason: String=host.game.inventory.purchase_reason(selected,host.game.economy.coins) if tab=="supplies" else host.game.shop.reason(tab,selected,host.game.economy,host.game.plants)
	buy_button=Art.button(detail,"Buy · %d" % data.price,Rect2(x+14,539,176,42),_buy,"ui/icons/Icon_Coins.png")
	buy_button.disabled=not reason.is_empty()
	buy_button.tooltip_text=reason
	requirement_note=Art.label(detail,reason,Rect2(x-2,481,202,42),13,false,true)
	requirement_note.name="ShopRequirement"
	requirement_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func _buy() -> void:
	if tab=="supplies":host._buy_supply(selected)
	else:host._begin_purchase(tab,selected)
