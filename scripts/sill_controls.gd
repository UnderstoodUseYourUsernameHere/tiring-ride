extends Node2D

@export var pomegranate_texture: Texture2D
@export var aril_seed_texture: Texture2D

const GEAR_BAR_RECT := Rect2(66.0, 654.0, 180.0, 34.0)
const VENT_RECT := Rect2(272.0, 654.0, 100.0, 34.0)
const BRAKE_RECT := Rect2(384.0, 654.0, 104.0, 34.0)
const POMEG_HIT_RECT := Rect2(950.0, 634.0, 76.0, 74.0)
const SEEDS_HIT_RECT := Rect2(1038.0, 644.0, 180.0, 56.0)

var _brake_mouse: bool = false
var _brake_key: bool = false
var _dragging_gear: bool = false

var _pulse_time: float = 0.0
var _steam_accum: float = 0.0
var _steam_puffs: Array[Dictionary] = []
var _popups: Array[Dictionary] = []

func _process(delta: float) -> void:
	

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
			get_viewport().set_input_as_handled()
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
	
	## Gear stuff
	var rail_y: float = GEAR_BAR_RECT.get_center().y 
	draw_string(font, Vector2(66.0, 646.0), "Gear  -  %d km/h" % roundi(TransitState.current_speed * 3.6), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, text_col)
	draw_line(Vector2(_gear_x(1), rail_y), Vector2(_gear_x(4), rail_y), line_col, 2.0)
	for g in range(1, 5):
		var gx: float = _gear_x(g)
		draw_line(Vector2(gx, rail_y - 6.0), Vector2(gx, rail_y + 6.0), line_col, 2.0)
		draw_string(font, Vector2(gx - 3.5, 704.0), str(g), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, text_col)
	draw_circle(Vector2(_gear_x(TransitState.current_gear), rail_y), 8.0, Color(0.84, 0.88, 0.92))
	
	## Vent and brake stuff
	_draw_sill_switch(VENT_RECT, "VENT [V]", TransitState.vent_open, Color(0.42, 0.56, 0.66))
	_draw_sill_switch(BRAKE_RECT, "BRAKE [B]", TransitState.brake_held, crimson)
	
	## Engine temp stuff and center sill stuff
	var temp_col := crimson if (TransitState.overheated or TransitState.engine_heat > 75.0) else Color(0.52, 0.60, 0.68)
	draw_string(font, Vector2(512.0, 660.0), "ENGINE TEMP" + ("  [OVERHEAT]" if TransitState.overheated else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, temp_col)
	draw_rect(Rect2(512.0, 666.0, 180.0, 5.0), Color(0.10, 0.13, 0.17))
	draw_rect(Rect2(512.0, 666.0, 180.0 * TransitState.engine_heat / 100.0, 5.0), temp_col)
	
	var focus_col := crimson if TransitState.focus < 35.0 else Color(0.52, 0.60, 0.68)
	draw_string(font, Vector2(512.0, 688.0), "FOCUS", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, focus_col)
	draw_rect(Rect2(512.0, 694.0, 180.0, 5.0), Color(0.10, 0.13, 0.17))
	draw_rect(Rect2(512.0, 694.0, 180.0 * TransitState.focus / 100.0, 5.0), focus_col)
	
	## Pomegranate stuff on the sill
	var p_center := POMEG_HIT_RECT.get_center()
	var has_fruit: bool = TransitState.pomegranates_whole > 0
	if pomegranate_texture != null:
		var tex_size: Vector2 = pomegranate_texture.get_size()
		var scale_f: float = 54.0 / maxf(tex_size.x, tex_size.y)
		var draw_sz: Vector2 = tex_size * scale_f
		var modulate := Color(1.0, 1.0, 1.0, 1.0 if has_fruit else 0.28)
		draw_texture_rect(pomegranate_texture, Rect2(p_center - draw_sz * 0.5, draw_sz), false, modulate)
	else:
		var placeholder_col := crimson if has_fruit else Color(0.20, 0.16, 0.18)
		draw_circle(p_center + Vector2(0.0, 3.0), 20.0, placeholder_col)
		draw_rect(Rect2(p_center.x - 4.0, p_center.y - 22.0, 8.0, 6.0), placeholder_col)
	
	draw_string(font, Vector2(POMEG_HIT_RECT.position.x + 2.0, 712.0), "x%d [P]" % TransitState.pomegranates_whole, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, text_col)
	
	## The loose seeds or something
	draw_string(font, Vector2(SEEDS_HIT_RECT.position.x, 656.0), "SEEDS [E]", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, text_col)
	for i in range(5):
		var sc := Vector2(SEEDS_HIT_RECT.position.x + 12.0 + float(i) * 26.0, 678.0)
		var active: bool = i < TransitState.arils_left
		if aril_seed_texture != null:
			draw_texture_rect(aril_seed_texture, Rect2(sc - Vector2(8.0, 8.0), Vector2(16.0, 16.0)), false, Color(1.0, 1.0, 1.0, 0.95 if active else 0.18))
		else:
			draw_circle(sc, 6.0, crimson if active else Color(0.14, 0.16, 0.20))

func _draw_sill_switch(rect: Rect2, label: String, active: bool, active_col: Color) -> void:
	var font := ThemeDB.fallback_font
	draw_rect(rect, active_col * Color(1, 1, 1, 0.28) if active else Color(0.07, 0.09, 0.12))
	draw_rect(rect, active_col if active else Color(0.24, 0.30, 0.36), false, 1.5)
	draw_string(font, rect.position + Vector2(12.0, 21.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.84, 0.90, 0.95) if active else Color(0.58, 0.66, 0.74))
