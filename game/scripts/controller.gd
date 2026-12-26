extends RefCounted
## Interpret physical buttons before Godot's built-in ui_accept consumes them.
## Bindings are device-independent so a controller can reconnect mid-session.
const DEFAULT := {
	"accept":"j0","back":"j1","camp":"j2","pack":"j3",
	"journal":"j6","wardrobe":"j9","guide":"j10","dungeon":"j4"
}
const NAMES := {
	"accept":"Confirm / Interact","back":"Back / Cancel","camp":"Camp / Guard",
	"pack":"Pack / Spells","journal":"Journal / Auto","wardrobe":"Wardrobe / Prev",
	"guide":"Follow / Next","dungeon":"Dungeon"
}
const KEYS := ["A","B","X","Y","Select","Home","Start","L3","R3","L1","R1"]
var mapping := DEFAULT.duplicate()

func restore(saved: Variant) -> bool:
	if not saved is Dictionary or saved.size()!=DEFAULT.size(): return false
	for id in DEFAULT:
		var value: Variant = saved.get(id)
		if not value is String or value.left(1) not in ["j","k"] or not value.substr(1).is_valid_int(): return false
		if saved.values().count(value)!=1 or value.substr(1).to_int()<0: return false
	mapping = saved.duplicate()
	return true

static func token(event: InputEvent) -> String:
	if event is InputEventJoypadButton:
		if event.button_index in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]: return ""
		return "j%d"%event.button_index
	if event is InputEventKey:
		if event.keycode in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_SHIFT,KEY_META,KEY_ALT,KEY_CTRL,KEY_TAB]: return ""
		return "k%d"%(event.keycode if event.keycode!=KEY_NONE else event.physical_keycode)
	return ""

func bind(id: String, code: String) -> bool:
	if id not in mapping or code=="": return false
	var other: Variant = mapping.find_key(code)
	if other!=null: mapping[other] = mapping[id]
	mapping[id] = code
	return true

func action(code: String) -> String:
	var id: Variant = mapping.find_key(code)
	if id!=null: return id
	if code in ["k%d"%KEY_ENTER,"k%d"%KEY_KP_ENTER,"k%d"%KEY_SPACE]: return "accept"
	if code in ["k%d"%KEY_ESCAPE,"k%d"%KEY_BACK]: return "back"
	return ""

static func label(code: String) -> String:
	var index := code.substr(1).to_int()
	if code.begins_with("j"): return KEYS[index] if index>=0 and index<KEYS.size() else "Pad %d"%index
	return OS.get_keycode_string(index)

static func clickable(node: Control, scope: Control) -> bool:
	return is_instance_valid(node) and scope.is_ancestor_of(node) and node.is_visible_in_tree() and not node.is_queued_for_deletion() and node.focus_mode!=Control.FOCUS_NONE and not (node is BaseButton and node.disabled)

static func confirm(scope: Control) -> bool:
	var item := scope.get_viewport().gui_get_focus_owner()
	if not clickable(item,scope):
		for child in scope.find_children("*","BaseButton",true,false):
			if clickable(child,scope):
				child.grab_focus()
				break
		return true
	if not item is BaseButton: return false
	# Press once on the edge. A release on a different menu must never select it.
	item.button_down.emit()
	if item.toggle_mode: item.button_pressed = not item.button_pressed
	item.button_up.emit()
	item.pressed.emit()
	return true

static func move(scope: Control, event: InputEvent) -> bool:
	var direction := Vector2.ZERO
	if event is InputEventJoypadButton and event.pressed:
		direction = {JOY_BUTTON_DPAD_DOWN:Vector2.DOWN,JOY_BUTTON_DPAD_UP:Vector2.UP,JOY_BUTTON_DPAD_LEFT:Vector2.LEFT,JOY_BUTTON_DPAD_RIGHT:Vector2.RIGHT}.get(event.button_index,Vector2.ZERO)
	elif event.is_action_pressed("ui_down",true): direction = Vector2.DOWN
	elif event.is_action_pressed("ui_up",true): direction = Vector2.UP
	elif event.is_action_pressed("ui_left",true): direction = Vector2.LEFT
	elif event.is_action_pressed("ui_right",true): direction = Vector2.RIGHT
	if direction==Vector2.ZERO: return false
	var from := scope.get_viewport().gui_get_focus_owner()
	if not clickable(from,scope): return confirm(scope)
	if from is TextEdit and from.has_focus() and from.editable and event is InputEventKey: return false
	if from is Slider and direction.x!=0 and from.editable:
		from.value += maxf(from.step,0.05)*direction.x
		return true
	# Explicitly restrict navigation to the top modal. Allow partial overlap
	# across rows (large buttons, spell cards, isometric rooms).
	var rect := from.get_global_rect()
	var next: Control
	var best := INF
	for item in scope.find_children("*","Control",true,false):
		if item==from or not clickable(item,scope): continue
		if not (item is BaseButton or item is Slider or item is TextEdit): continue
		var area: Rect2 = item.get_global_rect()
		var delta := area.get_center()-rect.get_center()
		var forward := direction.dot(delta)
		if forward<1: continue
		var across := absf(direction.orthogonal().dot(delta))
		var radius := (rect.size+area.size)*0.5
		var side := maxf(0,across-absf(direction.orthogonal().dot(radius)))
		var distance := maxf(0,forward-absf(direction.dot(radius)))+2.75*side+0.32*across+0.12*forward
		if distance<best:
			best = distance
			next = item
	if next: next.grab_focus()
	return true

static func movement() -> Vector2:
	var vector := Vector2.ZERO
	for joy in Input.get_connected_joypads():
		var stick := Vector2(Input.get_joy_axis(joy,JOY_AXIS_LEFT_X),Input.get_joy_axis(joy,JOY_AXIS_LEFT_Y))
		var pad := Vector2(float(Input.is_joy_button_pressed(joy,JOY_BUTTON_DPAD_RIGHT))-float(Input.is_joy_button_pressed(joy,JOY_BUTTON_DPAD_LEFT)),float(Input.is_joy_button_pressed(joy,JOY_BUTTON_DPAD_DOWN))-float(Input.is_joy_button_pressed(joy,JOY_BUTTON_DPAD_UP)))
		for v in [stick,pad]:
			if v.length_squared()>vector.length_squared(): vector = v
	return vector.limit_length()
