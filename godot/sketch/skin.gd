extends RefCounted
const ROOT = "res://sketch_v3/"
const BODY = preload("res://sketch_v3/ui/fonts/Body.ttf")
const HEADING = preload("res://sketch_v3/ui/fonts/Heading.ttf")
const INK = Color("503d4f")

static func image(parent: Node, path: String, rect: Rect2) -> TextureRect:
	var n := TextureRect.new()
	n.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	n.texture = load(ROOT + path)
	n.position = rect.position
	n.size = rect.size
	n.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	n.size = rect.size
	n.stretch_mode = TextureRect.STRETCH_SCALE
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(n)
	n.set_deferred("size", rect.size)
	return n

static func label(parent: Node, text: String, rect: Rect2, size: int = 16, heading: bool = false, center: bool = false) -> Label:
	var n := Label.new()
	n.text = text
	n.position = rect.position
	n.size = rect.size
	n.add_theme_font_override("font", HEADING if heading else BODY)
	n.add_theme_font_size_override("font_size", size)
	n.add_theme_color_override("font_color", INK)
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(n)
	n.set_deferred("size", rect.size)
	return n

static func box(color: Color, border: Color = Color("ad917b"), radius: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 10
	s.content_margin_right = 10
	return s

static func button(parent: Node, text: String, rect: Rect2, callback: Callable, icon: String = "") -> Button:
	var n := Button.new()
	n.position = rect.position
	n.size = rect.size
	n.text = text
	n.add_theme_font_override("font", BODY)
	n.add_theme_font_size_override("font_size", 16)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var s := StyleBoxTexture.new()
		s.texture = load(ROOT + "ui/controls/Button_Blank.png")
		s.region_rect = Rect2(8,19,368,90)
		s.texture_margin_left = 0
		s.texture_margin_right = 0
		s.texture_margin_top = 0
		s.texture_margin_bottom = 0
		s.content_margin_left = 43 if not icon.is_empty() else 12
		s.content_margin_right = 12
		s.modulate_color = Color("e4d5b8") if state == "disabled" else Color("d4e5b5") if state == "pressed" else Color("fff5d4") if state == "hover" else Color.WHITE
		n.add_theme_stylebox_override(state, s)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		n.add_theme_color_override(state, INK)
	n.add_theme_color_override("font_disabled_color", Color("887c75"))
	if not icon.is_empty():
		image(n,icon,Rect2(12,(rect.size.y-28)/2,28,28))
	n.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	n.pressed.connect(callback)
	parent.add_child(n)
	n.set_deferred("size", rect.size)
	return n

static func bar(parent: Node, rect: Rect2, tint: Color) -> ProgressBar:
	var n := ProgressBar.new()
	n.position = rect.position
	n.size = rect.size
	n.show_percentage = false
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.add_theme_stylebox_override("background",box(Color("f6e7ce"),Color("9e7b62"),8))
	n.add_theme_stylebox_override("fill",box(tint,tint,8))
	parent.add_child(n)
	n.set_deferred("size", rect.size)
	return n

static func species_art(id: String) -> String:
	return {"dewdrop_fern":"Dewdrop_Fern","sunbud":"Sunbud","mossbell":"Mossbell","moonflower":"Moonflower","emberleaf":"Emberleaf","stardew_fern":"Stardew_Fern","crystal_orchid":"Crystal_Orchid","aurora_vine":"Aurora_Vine"}[id]

static func thumbnail(parent: Node, species, stage: String, rect: Rect2) -> TextureRect:
	var n := TextureRect.new()
	n.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var texture: Texture2D = load(species.sprite_paths[stage])
	var a := AtlasTexture.new()
	a.atlas = texture
	a.region = texture.get_image().get_used_rect()
	n.texture = a
	n.position = rect.position
	n.size = rect.size
	n.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	n.size = rect.size
	n.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(n)
	n.set_deferred("size", rect.size)
	return n

static func cropped(parent: Node, path: String, rect: Rect2) -> TextureRect:
	var n := TextureRect.new()
	n.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var texture: Texture2D = load(ROOT + path)
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = texture.get_image().get_used_rect()
	n.texture = atlas
	n.position = rect.position
	n.size = rect.size
	n.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(n)
	n.set_deferred("size",rect.size)
	return n
