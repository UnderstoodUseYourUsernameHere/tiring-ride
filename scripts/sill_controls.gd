extends Node2D

@export var pomegranate_texture: Texture2D
@export var aril_seed_texture: Texture2D

const GEAR_BAR_RECT := Rect2(66.0, 654.0, 180.0, 34.0)
const VENT_RECT := Rect2(272.0, 654.0, 92.0, 34.0)
const BRAKE_RECT := Rect2(378.0, 654.0, 96.0, 34.0)
const POMEG_HIT_RECT := Rect2(968.0, 634.0, 76.0, 74.0)
const SEEDS_HIT_RECT := Rect2(1056.0, 646.0, 158.0, 52.0)

var _brake_mouse: bool = false
var _brake_key: bool = false

func _process(delta: float) -> void:
	queue_redraw()

func _sync_brake() -> void:
	TransitState.brake_held = _brake_mouse or _brake_key

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.keycode == KEY_B:
			_brake_key = ke.pressed
			_sync_brake()
			get_viewport().set_input_as_handled()
			return
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_V:
				TransitState.vent_open = not TransitState.vent_open
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_P:
				TransitState.crack_pomegranate()
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_E:
				TransitState.eat_aril()
				get_viewport().set_input_as_handled()
		return
	
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if not mb.pressed:
			if _brake_mouse:
				_brake_mouse = false
				_sync_brake()
			return
		
		var p: Vector2 = mb.position
		if GEAR_BAR_RECT.has_point(p):
			var t: float = clampf((p.x - GEAR_BAR_RECT.position.x) / GEAR_BAR_RECT.size.x, 0.0, 1.0)
			TransitState.set_gear(1 + roundi(t * 3.0))
			get_viewport().set_input_as_handled()
		elif VENT_RECT.has_point(p):
			TransitState.vent_open = not TransitState.vent_open
			get_viewport()
		elif BRAKE_RECT.has_point(p):
			_brake_mouse = true
			_sync_brake()
			get_viewport().set_input_as_handled()
		elif POMEG_HIT_RECT.has_point(p):
			TransitState.crack_pomegranate()
			get_viewport().set_input_as_handled()
		elif SEEDS_HIT_RECT.has_point(p):
			TransitState.eat_aril()
			get_viewport().set_input_as_handled()

func _gear_x(gear: int) -> float:
	return lerpf(GEAR_BAR_RECT.position.x + 14.0, GEAR_BAR_RECT.end.x - 14.0, float(gear - 1) / 3.0)

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var line_col := Color(0.26, 0.32, 0.39)
	var text_col := Color(0.68, 0.74, 0.82, 0.85)
	var crimson := Color(0.78, 0.24, 0.32)
	
	var rail_y: float = GEAR_BAR_RECT.get_center().y
	draw_string(font, Vector2(66.0, 646.0), "Gear  -  %d km/h" % roundi(TransitState.current_speed * 3.6), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, text_col)
	draw_line(Vector2(_gear_x(1), rail_y), Vector2(_gear_x(4), rail_y), line_col, 2.0)
