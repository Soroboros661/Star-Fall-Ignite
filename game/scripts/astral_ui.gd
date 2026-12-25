extends RefCounted
static var reduced_motion := false
static func frame(fill: Color, edge: Color, width: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(width)
	s.set_corner_radius_all(5)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	s.shadow_color = Color(0.02,0.04,0.09,0.65)
	s.shadow_size = 5
	return s
static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 22
	t.set_color("font_color","Label",Color("#e9e6da"))
	t.set_stylebox("panel","PanelContainer",frame(Color("#0b1528f5"),Color("#ac9160"),2))
	for state in ["normal","hover","pressed","focus","disabled"]:
		var fill := Color("#142337")
		var edge := Color("#8c8269")
		if state == "hover" or state == "focus":
			fill = Color("#344e68")
			edge = Color("#f4d394")
		elif state == "pressed":
			fill = Color("#51627b")
		elif state == "disabled":
			fill = Color("#202737")
			edge = Color("#454c58")
		t.set_stylebox(state,"Button",frame(fill,edge,2))
	t.set_color("font_color","Button",Color("#f6e9c9"))
	t.set_color("font_disabled_color","Button",Color("#9299a7"))
	t.set_constant("separation","VBoxContainer",12)
	t.set_constant("separation","HBoxContainer",8)
	return t
static func reveal(panel: Control) -> void:
	if reduced_motion: return
	panel.modulate.a = 0.0
	var end := panel.position
	panel.position += Vector2(0,18)
	var tween := panel.create_tween().set_parallel(true)
	tween.tween_property(panel,"modulate:a",1.0,0.24)
	tween.tween_property(panel,"position",end,0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
static func heading(value: String) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",28)
	label.add_theme_color_override("font_color",Color("#f2ce88"))
	return label
static func wire_button(button: Button) -> void:
	button.button_down.connect(func():
		if reduced_motion: return
		button.pivot_offset = button.size*0.5
		var tween := button.create_tween()
		tween.tween_property(button,"scale",Vector2.ONE*0.95,0.06)
		tween.tween_property(button,"scale",Vector2.ONE,0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	button.focus_entered.connect(func(): pulse(button))
	button.mouse_entered.connect(func(): pulse(button))
static func pulse(button: Button) -> void:
	if reduced_motion: return
	button.self_modulate = Color(1.15,1.12,1.03)
	button.create_tween().tween_property(button,"self_modulate",Color.WHITE,0.18)

static func stagger(row: Container) -> void:
	if reduced_motion: return
	for item in row.get_children():
		item.modulate.a = 0.0
		var tween := item.create_tween()
		tween.tween_interval(0.045*item.get_index())
		tween.tween_property(item,"modulate:a",1.0,0.18)

static func accent(button: Button, color: Color) -> void:
	var normal := frame(Color("#142337"),color,1)
	normal.border_width_left = 5
	button.add_theme_stylebox_override("normal",normal)
	button.add_theme_color_override("font_color",color)
	for state in ["focus","hover","pressed"]:
		var style := frame(Color("#15263c").lerp(color,0.22),color,2)
		style.border_width_left = 5
		button.add_theme_stylebox_override(state,style)
