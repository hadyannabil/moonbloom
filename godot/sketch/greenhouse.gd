extends Node2D
## GP03 model and transaction layer; V3 presentation is kept separate.
const Session = preload("res://godot/gameplay/game_session.gd")
const Catalog = preload("res://godot/gameplay/species_catalog.gd")
const Art = preload("res://godot/sketch/skin.gd")
const Rig = preload("res://godot/sketch/plant_adapter.gd")
const Market = preload("res://godot/sketch/market.gd")
const SlotHit = preload("res://godot/sketch/slot_hit.gd")
const Pots = preload("res://godot/gameplay/pot_catalog.gd")
const FLOORS = [
	Vector2(318,548), Vector2(493,548), Vector2(668,548), Vector2(843,548),
	Vector2(405.5,372), Vector2(580.5,372), Vector2(755.5,372)
]
const ENV = "environment/rev052/"
const ART_SCALE = Vector2(1280.0 / 1672.0, 720.0 / 940.0)
const REAR_TABLE_RECT = Rect2(Vector2(426,466)*ART_SCALE,Vector2(688,42)*ART_SCALE)
const FRONT_PLANT_SCALE = 0.34
const REAR_TIER_PLANT_SCALE = 0.235
const Fireflies = preload("res://godot/sketch/fireflies.gd")
const SaveStore = preload("res://godot/gameplay/save_store.gd")
var autosave_enabled: bool = true
var load_error: String = ""
var game = Session.new()
var selected_id: String = "tutorial_fern"
var tool: String = "inspect"
var move_source: String = ""
var pending_sale: String = ""
var placement_token: int = -1
var restart_armed: bool = false
var visuals: Dictionary = {}
var slot_hits: Array[Button] = []
var slot_marks: Array[TextureRect] = []
var slot_labels: Array[Label] = []
var refs: Dictionary = {}
var ui: Control
var inspector: Control
var portrait: Control
var market
var repot_panel: Control
var details_panel: Control
var toast: Label
var toast_left: float = 0.0
var bg_night: TextureRect
var night_bench: TextureRect
var shelf: TextureRect
var locks: Array[Button] = []
var cat: Sprite2D
var cat_elapsed := 0.0
var phase_tween: Tween
var transitioning: bool = false
var water_display: float = -1.0
var water_tween: Tween
var hint_left: float = 0.0
var hit_cache_frame: int = -1
var hit_cache_point := Vector2.INF
var hit_cache_slot: int = -1

func _ready() -> void:
	autosave_enabled = not _is_qa()
	if autosave_enabled:
		load_error = SaveStore.load_game(game)
		if not load_error.is_empty(): autosave_enabled = false
	_build_world()
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	_build_hud()
	_build_inspector()
	var modal_layer := CanvasLayer.new()
	modal_layer.layer = 10
	add_child(modal_layer)
	market = Market.new()
	modal_layer.add_child(market)
	market.host = self
	game.changed.connect(_on_game_changed)
	_refresh()
	_notify("Welcome · choose a tool, then a plant" if load_error.is_empty() else load_error)

func _build_world() -> void:
	var room := Rect2(0, 0, 1280, 720)
	var day_room := Art.image(self, ENV+"room_day.png", room)
	bg_night = Art.image(self, ENV+"room_night.png", room)
	day_room.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bg_night.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var night: bool = game.days.is_night()
	bg_night.modulate.a = float(night)
	var lights := Fireflies.new()
	lights.scale = ART_SCALE
	bg_night.add_child(lights)
	shelf = _bench_layer(day_room)
	night_bench = _bench_layer(bg_night)
	bg_night.self_modulate = Color(0.82,0.78,0.86)
	night_bench.self_modulate = bg_night.self_modulate
	night_bench.modulate.a = float(night)
	# The cushion is painted into the room. A soft contact shadow stays under
	# the cat's belly while the six breathing frames share one floor anchor.
	var soft_edge := Gradient.new()
	soft_edge.colors = PackedColorArray([Color("#481d38bf"),Color("#481d3800")])
	var shadow_texture := GradientTexture2D.new()
	shadow_texture.gradient = soft_edge
	shadow_texture.fill = GradientTexture2D.FILL_RADIAL
	shadow_texture.fill_from = Vector2(0.5,0.5)
	shadow_texture.fill_to = Vector2(1.0,0.5)
	var shadow := Sprite2D.new()
	shadow.texture = shadow_texture
	shadow.position = Vector2(87,401)
	shadow.scale = Vector2(96,15) / shadow_texture.get_size()
	add_child(shadow)
	cat = Sprite2D.new()
	cat.texture = preload("res://sketch_v3/environment/rev050/idle_breathe_6.png")
	cat.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	cat.hframes = 6
	cat.centered = false
	cat.scale = Vector2.ONE * 0.26
	cat.position = Vector2(87,404) - Vector2(198,258) * cat.scale
	cat.modulate = Color(0.82,0.68,0.70) if night else Color.WHITE
	add_child(cat)

func _bench_layer(room: TextureRect) -> TextureRect:
	# Reuse the exact painted pixels to occlude garden lights at the tabletop.
	var section := AtlasTexture.new()
	section.atlas = room.texture
	section.region = Rect2(426,466,688,42)
	section.filter_clip = true
	var bench := TextureRect.new()
	bench.texture = section
	bench.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bench.position = REAR_TABLE_RECT.position
	bench.size = REAR_TABLE_RECT.size
	bench.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bench.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bench.z_index = 1
	add_child(bench)
	return bench

func _build_hud() -> void:
	refs.day = Art.button(ui,"Day 01",Rect2(795,25,150,42),func():pass,"ui/icons/Icon_Light.png")
	refs.day.mouse_filter = Control.MOUSE_FILTER_IGNORE
	refs.coins = Art.button(ui,"100",Rect2(956,25,130,42),func():pass,"ui/icons/Icon_Coins.png")
	refs.coins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	refs.rep = Art.button(ui,"0",Rect2(1097,25,118,42),_show_unlocks,"ui/icons/Icon_Reputation.png")
	refs.restart = Art.button(ui,"↻",Rect2(1224,27,40,38),_restart)
	refs.restart.tooltip_text = "Restart greenhouse"
	var tools_data = [["water","Water","Watering_Can"],["prune","Prune","Prune"],["repot","Repot","Repot"],["move","Move","Move"],["shop","Shop","Shop"]]
	for i in range(tools_data.size()):
		var item: Array = tools_data[i]
		var b := Art.button(ui,item[1],Rect2(240+i*138,653,132,44),_choose_tool.bind(item[0]),"ui/icons/Icon_"+item[2]+".png")
		b.toggle_mode = true
		refs["tool_"+item[0]] = b
	refs.inspect = Art.button(ui,"Inspect",Rect2(210,24,100,36),_choose_tool.bind("inspect"))
	refs.inspect.hide()
	refs.phase = Art.button(ui,"Enter Night",Rect2(1034,653,232,44),_advance_phase,"ui/icons/Icon_Night.png")
	refs.hint = Art.label(ui,"",Rect2(290,621,600,27),16,false,true)
	refs.hint.add_theme_stylebox_override("normal",Art.box(Color("fff1dce8")))
	refs.hint.hide()
	toast = Art.label(ui,"",Rect2(355,84,570,34),16,false,true)
	toast.add_theme_stylebox_override("normal",Art.box(Color("fff4dfef")))
	toast.hide()
	for i in range(4,7):
		var point: Vector2 = FLOORS[i]
		var lock := Art.button(ui,"Locked",Rect2(point.x-42,point.y-34,84,33),_open_supplies)
		lock.tooltip_text = "Unlock all three rear slots · 110 Coins"
		locks.append(lock)

func _build_inspector() -> void:
	inspector = Control.new()
	inspector.position = Vector2(950,104)
	inspector.size = Vector2(320,500)
	inspector.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(inspector)
	Art.image(inspector,"ui/panels/Botanical_Inspector.png",Rect2(0,0,320,500))
	refs.title = Art.label(inspector,"",Rect2(58,49,218,32),21,true,true)
	refs.stage = Art.label(inspector,"",Rect2(65,83,208,24),15,false,true)
	refs.stage.add_theme_color_override("font_color",Color("856a9f"))
	refs.stage.mouse_filter = Control.MOUSE_FILTER_PASS
	Art.button(inspector,"×",Rect2(276,23,30,30),func():selected_id="";_refresh())
	portrait = Control.new()
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inspector.add_child(portrait)
	Art.image(inspector,"ui/icons/Icon_Health.png",Rect2(46,246,26,26))
	Art.label(inspector,"Health",Rect2(77,244,96,28))
	refs.health_value = Art.label(inspector,"",Rect2(211,244,66,28),16,false,true)
	refs.health = Art.bar(inspector,Rect2(77,274,196,13),Color("d47e99"))
	Art.image(inspector,"ui/icons/Icon_Water.png",Rect2(46,297,26,26))
	Art.label(inspector,"Water",Rect2(77,294,96,28))
	refs.water_value = Art.label(inspector,"",Rect2(211,294,66,28),16,false,true)
	refs.water = Art.bar(inspector,Rect2(77,324,196,13),Color("65b4c0"))
	Art.image(inspector,"ui/icons/Icon_Light.png",Rect2(47,349,25,25))
	refs.light = Art.label(inspector,"",Rect2(77,348,197,27))
	refs.light.mouse_filter = Control.MOUSE_FILTER_PASS
	refs.status = Art.label(inspector,"",Rect2(57,379,225,42),14,false,true)
	refs.status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	refs.status.add_theme_color_override("font_color",Color("96564f"))
	refs.sell = Art.button(inspector,"",Rect2(58,426,155,37),_sell,"ui/icons/Icon_Coins.png")
	refs.detail = Art.button(inspector,"…",Rect2(223,426,51,37),_show_details)
	refs.detail.tooltip_text = "Plant details"
	refs.moonlight = Art.button(ui,"Moonlight Care",Rect2(983,605,269,37),_moonlight,"ui/icons/Icon_Night.png")
	refs.moonlight.hide()

func _sync_slots() -> void:
	while slot_hits.size() < game.plants.slots.size():
		var i := slot_hits.size()
		var p: Vector2 = FLOORS[i]
		var is_shelf := i >= 4
		var mark := Art.image(self,"effects/Slot_Available.png",Rect2(p.x-(43 if is_shelf else 67),p.y-14,86 if is_shelf else 134,25))
		mark.z_index = 2 if is_shelf else 5
		slot_marks.append(mark)
		var hit := SlotHit.new()
		hit.host = self
		hit.slot_index = i
		hit.position = Vector2.ZERO
		hit.size = Vector2(1280,720)
		hit.flat = true
		for state in ["normal","hover","pressed","focus"]:hit.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		hit.pressed.connect(_slot_clicked.bind(i))
		ui.add_child(hit)
		ui.move_child(hit,0)
		slot_hits.append(hit)
		var label_rect := Rect2(p.x-41,p.y+10,82,22) if is_shelf else Rect2(p.x-62,p.y+13,124,24)
		var l := Art.label(ui,"",label_rect,12 if is_shelf else 13,false,true)
		l.add_theme_stylebox_override("normal",Art.box(Color("fff0d9df")))
		slot_labels.append(l)

func _refresh() -> void:
	hit_cache_frame = -1
	if ui == null: return
	_sync_slots()
	var locked: bool = game.days.busy or game.action_busy or placement_token >= 0
	refs.day.text = "Day %02d" % game.days.day
	refs.day.get_child(0).texture = load(Art.ROOT+"ui/icons/Icon_Night.png" if game.days.is_night() else Art.ROOT+"ui/icons/Icon_Light.png")
	refs.day.tooltip_text = "Nighttime" if game.days.is_night() else "Daytime"
	refs.coins.text = str(game.economy.coins)
	refs.rep.text = str(game.economy.reputation)
	refs.phase.text = "End Day" if game.days.is_night() else "Enter Night"
	refs.phase.disabled = locked
	refs.restart.disabled = locked
	for lock in locks:
		lock.visible = not game.inventory.shelf_owned
		lock.disabled = locked
	refs.rep.disabled = locked
	for name in ["water","prune","repot","move","shop"]:
		refs["tool_"+name].disabled = locked
		refs["tool_"+name].set_pressed_no_signal(tool==name)
	for id in visuals.keys():
		if not game.plants.plants.has(id):
			visuals[id].queue_free()
			visuals.erase(id)
	for p in game.plants.plants.values():
		if not visuals.has(p.id):
			var v = Rig.new()
			v.species = Art.species_art(p.species.species_id)
			v.growth_stage = p.stage().capitalize()
			v.pot_type = p.pot_id.capitalize()
			v.z_index = 3 if p.slot >= 4 else 6
			add_child(v)
			visuals[p.id]=v
		visuals[p.id].z_index = 3 if p.slot >= 4 else 6
		var plant_scale := FRONT_PLANT_SCALE
		if p.slot >= 4:
			plant_scale = REAR_TIER_PLANT_SCALE
		visuals[p.id].setup(p, FLOORS[p.slot], plant_scale, game.days.is_night())
	for i in range(slot_hits.size()):
		var p = game.plants.at_slot(i)
		var selecting := placement_token>=0 or not move_source.is_empty()
		var picked: bool = p != null and p.id == selected_id
		var icon := "Slot_Blocked" if selecting and p != null else "Slot_Selected" if picked else "Slot_Available"
		slot_marks[i].texture = load(Art.ROOT+"effects/"+icon+".png")
		slot_marks[i].visible = p==null or picked or selecting
		slot_marks[i].z_index = 7 if selecting and p==null else 2 if i>=4 else 5
		slot_labels[i].text = game.plants.slots[i].light
		slot_labels[i].visible = tool=="move" or selecting or p==null
		slot_hits[i].disabled = game.days.busy or game.action_busy
		slot_hits[i].tooltip_text = (p.species.display_name+" · "+p.stage().capitalize()+"\n" if p!=null else "Empty slot\n")+game.plants.slots[i].light
		if p!=null and (p.damaged_leaves or p.overgrown):slot_hits[i].tooltip_text+="\nPrune Needed"
	_refresh_inspector()

func _refresh_inspector() -> void:
	var p = game.plants.plants.get(selected_id)
	inspector.visible = p != null
	refs.moonlight.hide()
	if p == null:return
	var locked: bool = game.action_busy or game.days.busy or placement_token>=0
	refs.title.text=p.species.display_name
	refs.stage.text=p.stage().capitalize()
	refs.stage.tooltip_text="Growth %d%% · %d healthy days to mature" % [p.growth,p.species.healthy_days_to_mature]
	for child in portrait.get_children():child.queue_free()
	Art.thumbnail(portrait,p.species,p.stage(),Rect2(104,117,126,119))
	refs.health.value=p.health
	refs.health_value.text="%d%%" % p.health
	refs.water.value=p.water if water_display<0 else water_display
	refs.water_value.text="%d%%" % roundi(refs.water.value)
	var light: String=game.plants.light_for(p)
	refs.light.text=light
	refs.light.tooltip_text="Preferred: "+" / ".join(p.species.ideal_lights)
	var warnings: Array[String]=[]
	if p.health<80:warnings.append(p.health_condition())
	if p.water<p.species.water_min:warnings.append("Needs Water")
	elif p.water>p.species.water_max:warnings.append("Too Wet")
	if not light in p.species.ideal_lights:warnings.append("Wrong Light")
	if p.damaged_leaves or p.overgrown:warnings.append("Prune Needed")
	if p.source=="rescue" and p.problem_active(light):warnings.append("Rescue Active")
	refs.status.text=" · ".join(warnings)
	refs.sell.text=("Confirm · " if pending_sale==p.id else "Sell · ")+str(game.economy.price(p))
	refs.sell.disabled=p.stage()!="mature" or locked
	refs.sell.tooltip_text="Mature plants can be sold" if p.stage()!="mature" else "Click twice to confirm sale"
	refs.detail.disabled=locked
	if p.species.species_id=="moonflower" and game.days.is_night():
		refs.moonlight.show()
		var reason: String=game.care.moonlight_reason(p,game.days.day,true)
		refs.moonlight.disabled=locked or not reason.is_empty()
		refs.moonlight.text="Moonlight Queued" if p.last_moonlight_day==game.days.day else "Moonlight Care"
		refs.moonlight.tooltip_text=reason if not reason.is_empty() else "+10 Growth at End Day"

func _process(delta: float) -> void:
	cat_elapsed = fmod(cat_elapsed + delta, 3.6)
	cat.frame = int(cat_elapsed / 0.6) % 6
	if toast_left>0:
		toast_left-=delta
		if toast_left<=0:toast.hide()
	if hint_left>0:
		hint_left-=delta
		if hint_left<=0 and placement_token<0 and move_source.is_empty() and tool=="inspect":refs.hint.hide()

func _notify(text: String) -> void:
	toast.text=text
	toast.show()
	toast_left=2.8

func _hint(text: String, persistent: bool=false) -> void:
	refs.hint.text=text
	refs.hint.show()
	hint_left=0 if persistent else 4

func _modal_open() -> bool:
	return market.visible or is_instance_valid(repot_panel) or is_instance_valid(details_panel)

func _choose_tool(value: String) -> void:
	if game.action_busy or game.days.busy or placement_token>=0 or _modal_open():return
	tool="inspect" if tool==value else value
	move_source=""
	pending_sale=""
	restart_armed=false
	if tool=="shop":
		tool="inspect"
		refs.hint.hide()
		market.open("seed")
	else:
		if tool == "inspect": refs.hint.hide()
		else: _hint({"water":"Water · choose a plant", "prune":"Prune · choose a marked plant", "repot":"Repot · choose a plant, then a pot", "move":"Move · choose a plant"}[tool], true)
	_refresh()

func _slot_clicked(index: int) -> void:
	if _modal_open() or game.action_busy or game.days.busy:return
	if placement_token>=0:
		_place(index)
		return
	if not move_source.is_empty():
		var error: String=game.move(move_source,index)
		if error.is_empty():
			move_source="";tool="inspect";refs.hint.hide();_notify("Plant Moved")
		else:_notify(error)
		_refresh();return
	var p=game.plants.at_slot(index)
	selected_id=p.id if p!=null else ""
	pending_sale=""
	_refresh()
	if p==null:return
	match tool:
		"water":_water(p)
		"prune":_prune(p)
		"repot":_open_repot()
		"move":move_source=p.id;_hint("Choose an empty slot · Esc cancels",true);_refresh()

func _water(p) -> void:
	var before: int=p.water
	water_display=before
	var error: String=game.water(p.id)
	if not error.is_empty():water_display=-1;_notify(error);return
	game.action_busy=true
	_refresh()
	var rig=visuals[p.id]
	var on_soil=func():
		water_tween=create_tween()
		water_tween.tween_method(_animate_water,float(before),float(p.water),0.5)
		_notify("+%d Water" % (p.water-before))
	rig.soil_contact.connect(on_soil,CONNECT_ONE_SHOT)
	await rig.water()
	water_display=-1
	game.action_busy=false
	_refresh()

func _animate_water(value: float) -> void:
	water_display=value
	refs.water.value=value
	refs.water_value.text="%d%%" % roundi(value)

func _prune(p) -> void:
	var error: String=game.pruning.reason(p,game.days.day)
	if not error.is_empty():_notify(error);return
	game.action_busy=true
	_refresh()
	await visuals[p.id].prune()
	game.action_busy=false
	error=game.prune(p.id)
	_refresh()
	_notify("Pruned!" if error.is_empty() else error)

func _advance_phase() -> void:
	if _modal_open() or transitioning:return
	var end: bool=game.days.is_night()
	if not (game.begin_day() if end else game.begin_night()):return
	transitioning=true
	if end:game.commit_day()
	else:game.commit_night()
	phase_tween=create_tween().set_parallel(true)
	phase_tween.tween_property(bg_night,"modulate:a",0.0 if end else 1.0,0.8)
	phase_tween.tween_property(night_bench,"modulate:a",0.0 if end else 1.0,0.8)
	phase_tween.tween_property(cat,"modulate",Color.WHITE if end else Color(0.82,0.68,0.70),0.8)
	await phase_tween.finished
	# Growth effects are allowed to finish before accepting the next action.
	await get_tree().create_timer(0.4).timeout
	game.finish_day()
	transitioning=false
	move_source="";tool="inspect";refs.hint.hide()
	_refresh()
	_notify("Day %02d" % game.days.day if end else "Nighttime")

func _moonlight() -> void:
	var error: String=game.moonlight_care(selected_id)
	_notify("+10 Growth queued" if error.is_empty() else error)

func _sell() -> void:
	var p=game.plants.plants.get(selected_id)
	if p==null or p.stage()!="mature" or game.action_busy or game.days.busy:return
	if pending_sale!=p.id:pending_sale=p.id;_refresh_inspector();return
	var amount: int=game.sell(p.id)
	pending_sale=""
	if amount>0:_notify("Plant Sold · +%d Coins" % amount)
	_refresh()

func _begin_purchase(kind: String, item: String) -> void:
	var result: Dictionary=game.begin_purchase(kind,item)
	if result.has("error"):_notify(result.error);return
	market.hide()
	placement_token=result.token
	tool="inspect"
	_hint("Choose an empty slot · Esc cancels",true)
	_refresh()

func _place(index: int) -> void:
	var result: Dictionary=game.complete_purchase(placement_token,index)
	if not result.error.is_empty():_notify(result.error);return
	placement_token=-1
	selected_id=result.plant_id
	refs.hint.hide()
	_notify("Plant Purchased")
	_refresh()

func _buy_supply(item: String) -> void:
	var error: String=game.buy_supply(item)
	_notify("Rear slots unlocked · 7 total" if item in ["rear_table", "small_shelf"] and error.is_empty() else "Pot Purchased" if error.is_empty() else error)
	market.rebuild()

func _open_supplies() -> void:
	if game.action_busy or game.days.busy or placement_token>=0 or _modal_open():return
	market.open("supplies","rear_table")

func _make_modal(title: String, size: Vector2) -> Control:
	var layer:=CanvasLayer.new()
	layer.layer=12
	add_child(layer)
	var root:=Control.new()
	root.set_meta("layer",layer)
	layer.add_child(root)
	var dim:=ColorRect.new()
	dim.size=Vector2(1280,720)
	dim.color=Color(0.12,0.1,0.16,0.48)
	root.add_child(dim)
	var panel:=Control.new()
	panel.position=(Vector2(1280,720)-size)*0.5
	panel.size=size
	root.add_child(panel)
	Art.image(panel,"ui/panels/Parchment_Panel.png",Rect2(Vector2.ZERO,size))
	Art.label(panel,title,Rect2(60,58,size.x-120,38),25,true,true)
	Art.button(panel,"×",Rect2(size.x-72,56,34,34),func():_close_modal(root))
	root.set_meta("panel",panel)
	return root

func _close_modal(root: Control) -> void:
	if root==repot_panel:repot_panel=null
	if root==details_panel:details_panel=null
	root.get_meta("layer").queue_free()

func _open_repot() -> void:
	var p=game.plants.plants.get(selected_id)
	if p==null or _modal_open():return
	repot_panel=_make_modal("Choose a pot",Vector2(760,520))
	var panel: Control=repot_panel.get_meta("panel")
	for i in range(3):
		var id: String=Pots.IDS[i]
		var x:=88+i*196
		Art.cropped(panel,"pots/"+id.capitalize()+"_Pot.png",Rect2(x+18,100,144,124))
		Art.label(panel,id.capitalize()+" Pot",Rect2(x,228,180,26),18,true,true)
		Art.label(panel,"Equipped" if p.pot_id==id else "Available: %d" % game.inventory.pots[id],Rect2(x,262,180,22),15,false,true)
		var reason: String=game.inventory.repot_reason(p,id,game.days.day)
		var b:=Art.button(panel,"Use",Rect2(x+22,296,136,36),_repot.bind(id))
		b.disabled=not reason.is_empty()
		b.tooltip_text=Pots.DATA[id].effect+"\n"+reason
	var effect_note := Art.label(panel,"Clay / Ceramic: −15 Water per day   ·   Moss: −10",Rect2(85,350,590,27),16,false,true)
	effect_note.name = "PotEffectNote"
	var buy_pots := Art.button(panel,"Buy Pots",Rect2(302,405,155,38),func():_close_modal(repot_panel);market.open("supplies"))
	buy_pots.name = "BuyPots"

func _repot(id: String) -> void:
	var p=game.plants.plants.get(selected_id)
	if p==null:return
	var old: String=p.pot_id
	var error: String=game.repot(p.id,id)
	if not error.is_empty():_notify(error);return
	_close_modal(repot_panel)
	game.action_busy=true
	var rig=visuals[p.id]
	rig.pot_type=old.capitalize()
	rig.refresh()
	# Start animation before refresh so the model update cannot snap the pot.
	rig.repot(id.capitalize())
	_refresh()
	await rig.care_finished
	game.action_busy=false
	_refresh()
	_notify("Pot Changed")

func _show_details() -> void:
	var p=game.plants.plants.get(selected_id)
	if p==null or _modal_open():return
	details_panel=_make_modal(p.species.display_name,Vector2(660,440))
	var panel: Control=details_panel.get_meta("panel")
	var light: String=game.plants.light_for(p)
	var rows=["Growth: %d%% · %s" % [p.growth,p.stage().capitalize()],"Health: "+p.health_condition(),"Water: %d%% · Ideal %d–%d" % [p.water,p.species.water_min,p.species.water_max],"Light: "+light+" · Prefers "+" / ".join(p.species.ideal_lights),"Rescue: "+p.rescue_status(light),"Pruning: "+p.pruning_status(),"Sale quality: "+("+10%" if p.groomed else "Standard")]
	for i in range(rows.size()):Art.label(panel,rows[i],Rect2(88,100+i*37,500,32),16)

func _show_unlocks() -> void:
	if _modal_open() or game.action_busy or game.days.busy:return
	details_panel=_make_modal("Reputation",Vector2(660,440))
	var panel: Control=details_panel.get_meta("panel")
	for i in range(Catalog.IDS.size()):
		var s=Catalog.get_species(Catalog.IDS[i])
		Art.label(panel,"%d   ·   %s" % [s.unlock_reputation,s.display_name],Rect2(110,91+i*34,480,30),17)

func _restart() -> void:
	if _modal_open() or game.action_busy or game.days.busy:return
	if restart_armed:
		if not _is_qa():
			var error: String = SaveStore.save_game(Session.new())
			if not error.is_empty(): _notify(error);return
		get_tree().reload_current_scene()
	else:restart_armed=true;_notify("Restart? Click ↻ again to confirm")

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or game.action_busy or game.days.busy:return
	if is_instance_valid(repot_panel):_close_modal(repot_panel);return
	if is_instance_valid(details_panel):_close_modal(details_panel);return
	if market.visible:market.hide();return
	game.cancel_purchase()
	placement_token=-1;move_source="";tool="inspect";pending_sale="";restart_armed=false
	refs.hint.hide()
	_refresh()

func _is_qa() -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg.ends_with("-qa") or arg in ["--v3-demo", "--v3-capture"]: return true
	return false

func _on_game_changed() -> void:
	_refresh()
	if autosave_enabled and not game.days.busy and not game.action_busy and game.purchase_intent.is_empty():
		var error: String = SaveStore.save_game(game)
		if not error.is_empty(): _notify(error)

func _slot_at_point(point: Vector2) -> int:
	if hit_cache_frame == Engine.get_process_frames() and hit_cache_point == point: return hit_cache_slot
	hit_cache_frame = Engine.get_process_frames()
	hit_cache_point = point
	hit_cache_slot = -1
	# During placement the visible empty-slot marker is an explicit drop target.
	if placement_token >= 0 or not move_source.is_empty():
		for i in range(game.plants.slots.size()):
			if game.plants.at_slot(i) == null and Rect2(FLOORS[i]-Vector2(43,14),Vector2(86,28)).has_point(point):
				hit_cache_slot = i
				return i
	# Reverse draw order: visible foreground foliage owns its pixels, while
	# transparent gaps allow selection of the plants behind it.
	for i in [3,2,1,0,6,5,4]:
		if i >= game.plants.slots.size(): continue
		var p = game.plants.at_slot(i)
		if p == null or not visuals.has(p.id): continue
		var rig = visuals[p.id]
		for sprite in [rig.over,rig.damage,rig.plant,rig.pot]:
			if sprite.is_visible_in_tree() and sprite.texture != null and sprite.is_pixel_opaque(sprite.to_local(point)):
				hit_cache_slot = i
				return i
	# Empty slots retain a generous, clearly centered placement target.
	# Occupied slots only receive input through their visible artwork.
	for i in range(game.plants.slots.size()):
		if game.plants.at_slot(i) != null: continue
		var area := Rect2(FLOORS[i]-Vector2(42,90),Vector2(84,102))
		if area.has_point(point):
			hit_cache_slot = i
			return i
	return -1

