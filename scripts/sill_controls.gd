extends Node2D

@export var pomegranate_texture: Texture2D
@export var aril_seed_texture: Texture2D

const GEAR_BAR_RECT := Rect2(66.0, 654.0, 180.0, 34.0)
const VENT_RECT := Rect2(272.0, 654.0, 100.0, 34.0)
const BRAKE_RECT := Rect2(384.0, 654.0, 104.0, 34.0)
const POMEG_HIT_RECT := Rect2(950.0, 634.0, 76.0, 74.0)
const SEEDS_HIT_RECT := Rect2(1038.0, 644.0, 180.0, 56.0)
const AUTO_RECT := Rect2(726.0, 654.0, 88.0, 30.0)
const SLEEP_RECT := Rect2(822.0, 654.0, 88.0, 30.0)

var _brake_mouse: bool = false
var _brake_key: bool = false
var _dragging_gear: bool = false

var _pulse_time: float = 0.0
var _steam_accum: float = 0.0
var _steam_puffs: Array[Dictionary] = []
var _popups: Array[Dictionary] = []

func _process(delta: float) -> void:
	_pulse_time += delta * 4.5
	
	if TransitState.vent_open and TransitState.engine_heat > 22.0:
		_steam_accum += delta * 10.0
		while _steam_accum >= 1.0:
			_steam_accum -= 1.0
			var wind_push: float = -TransitState.current_speed * 1.4
			_steam_puffs.append({
				"pos": Vector2(VENT_RECT.get_center().x + randf_range(-18.0, 18.0), 626.0),
				"vel": Vector2(wind_push + randf_range(-10.0, 6.0), randf_range(-38.0, -22.0)),
				"life": 0.9,
				"r": randf_range(4.5, 8.5)
			})
	else:
		_steam_accum = 0.0
	
	for i in range(_steam_puffs.size() - 1, -1, -1):
		var puff: Dictionary = _steam_puffs[i]
		puff["pos"] += puff["vel"] * delta
		puff["r"] += 11.0 * delta
		puff["life"] -= delta
		if puff["life"] <= 0.0:
			_steam_puffs.remove_at(i)
	
	for i in range(_popups.size() - 1, -1, -1):
		var pop: Dictionary = _popups[i]
		pop["pos"].y -= 26.0 * delta
		pop["life"] -= delta
		if pop["life"] <= 0.0:
			_popups.remove_at(i)
	queue_redraw()

func _spawn_popup(text: String, pos: Vector2, col: Color) -> void:
	_popups.append({"text": text, "pos": pos, "col": col, "life": 1.1})

func _sync_brake() -> void:
	TransitState.brake_held = _brake_mouse or _brake_key

func _do_crack() -> void:
	var before: int = TransitState.arils_left
	TransitState.crack_pomegranate()
	if TransitState.arils_left > before:
		_spawn_popup("cracked 5 seeds", Vector2(POMEG_HIT_RECT.position.x - 10.0, 622.0), Color(0.95, 0.52, 0.56))

func _do_eat() -> void:
	var before_focus: float = TransitState.focus
	var before_arils: int = TransitState.arils_left
	TransitState.eat_aril()
	if TransitState.focus > before_focus:
		_spawn_popup("+awkae", Vector2(SEEDS_HIT_RECT.position.x + 28.0, 622.0), Color(0.96, 0.78, 0.68))
	elif TransitState.arils_left > before_arils:
		_spawn_popup("cracked immediately!! eat again", Vector2(SEEDS_HIT_RECT.position.x, 622.0), Color(0.95, 0.52, 0.56))

func _gear_x(gear: int) -> float:
	return lerpf(GEAR_BAR_RECT.position.x + 14.0, GEAR_BAR_RECT.end.x - 14.0, float(gear - 1) / 3.0)

func _gear_from_x(x: float) -> int:
	var left_x: float = _gear_x(1)
	var right_x: float = _gear_x(4)
	var t: float = clampf((x - left_x) / (right_x - left_x), 0.0, 1.0)
	return 1 + roundi(t * 3.0)

func _unhandled_input(event: InputEvent) -> void:
	if TransitState.trip_complete or TransitState.trip_failed:
		_dragging_gear = false
		if _brake_mouse or _brake_key:
			_brake_mouse = false
			_brake_key = false
			_sync_brake()
		return
	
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
				_do_crack()
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_E:
				_do_eat()
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_A:
				TransitState.toggle_autopilot()
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_Z:
				TransitState.toggle_sleep()
				get_viewport().set_input_as_handled()
		return
	
	if event is InputEventMouseMotion and _dragging_gear:
		var mm := event as InputEventMouseMotion
		TransitState.set_gear(_gear_from_x(mm.position.x))
		get_viewport().set_input_as_handled()
		return
	
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if not mb.pressed:
			_dragging_gear = false
			if _brake_mouse:
				_brake_mouse = false
				_sync_brake()
			return
		
		var p: Vector2 = mb.position
		if GEAR_BAR_RECT.has_point(p):
			_dragging_gear = true
			TransitState.autopilot_on = false
			TransitState.is_sleeping = false
			TransitState.set_gear(_gear_from_x(p.x))
			get_viewport().set_input_as_handled()
		elif VENT_RECT.has_point(p):
			TransitState.vent_open = not TransitState.vent_open
			get_viewport().set_input_as_handled()
		elif BRAKE_RECT.has_point(p):
			_brake_mouse = true
			_sync_brake()
			get_viewport().set_input_as_handled()
		elif POMEG_HIT_RECT.has_point(p):
			_do_crack()
			get_viewport().set_input_as_handled()
		elif SEEDS_HIT_RECT.has_point(p):
			_do_eat()
			get_viewport().set_input_as_handled()
		elif AUTO_RECT.has_point(p):
			TransitState.toggle_autopilot()
			get_viewport().set_input_as_handled()
		elif SLEEP_RECT.has_point(p):
			TransitState.toggle_sleep()
			get_viewport().set_input_as_handled()

func _draw() -> void:
	var font := TransitState.UI_FONT
	var mouse_pos: Vector2 = get_local_mouse_position()
	var line_col := Color(0.26, 0.32, 0.39)
	var text_col := Color(0.68, 0.74, 0.82, 0.88)
	var crimson := Color(0.84, 0.28, 0.34)
	var good_col := Color(0.58, 0.80, 0.70)
	var pulse: float = 0.5 + 0.5 * sin(_pulse_time)
	
	## Steam puff stuff
	for puff in _steam_puffs:
		var a: float = clampf(puff["life"] / 0.9, 0.0, 1.0) * 0.24
		draw_circle(puff["pos"], puff["r"], Color(0.76, 0.82, 0.88, a))
	
	## Gear and speed stuff
	var rail_y: float = GEAR_BAR_RECT.get_center().y
	var rec_gear: int = TransitState.get_recommended_gear()
	var speed_kmh: int = roundi(TransitState.current_speed * 3.6)
	draw_string(font, Vector2(66.0, 646.0), "gear  /  %d km/h" % speed_kmh, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, text_col)
	
	## slot behind the rail stuff
	draw_rect(Rect2(_gear_x(1) - 6.0, rail_y - 3.0, (_gear_x(4) - _gear_x(1)) + 12.0, 6.0), Color(0.02, 0.03, 0.04))
	draw_line(Vector2(_gear_x(1), rail_y), Vector2(_gear_x(4), rail_y), line_col, 1.5)
	
	for g in range(1, 5):
		var gx: float = _gear_x(g)
		var strained: bool = TransitState.is_gear_strained(g)
		var is_rec: bool = (g == rec_gear and absf(TransitState.road_grade_degrees) > 2.5)
		
		var tick_col := line_col
		var num_col := text_col
		if strained:
			tick_col = crimson
			num_col = crimson
		elif is_rec:
			tick_col = good_col
			num_col = good_col
		
		draw_line(Vector2(gx, rail_y - 8.0), Vector2(gx, rail_y + 8.0), tick_col, 2.0)
		draw_string(font, Vector2(gx - 3.5, 704.0), str(g), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, num_col)
		if is_rec:
			draw_line(Vector2(gx - 6.0, 709.0), Vector2(gx + 6.0, 709.0), good_col, 1.5)
	
	var knob_pos := Vector2(_gear_x(TransitState.current_gear), rail_y)
	var knob_ring := crimson if TransitState.is_gear_strained(TransitState.current_gear) else Color(0.40, 0.48, 0.56)
	draw_circle(knob_pos, 9.0, knob_ring)
	draw_circle(knob_pos, 6.5, Color(0.84, 0.88, 0.92))
	
	## vent and brake switch stuff, like ford explorer rocker swithc (nvm too difficult)
	_draw_sill_switch(VENT_RECT, "vent [v]", TransitState.vent_open, Color(0.46, 0.62, 0.72), VENT_RECT.has_point(mouse_pos))
	_draw_sill_switch(BRAKE_RECT, "brake [b]", TransitState.brake_held, crimson, BRAKE_RECT.has_point(mouse_pos))
	_draw_sill_switch(AUTO_RECT, "auto [a]", TransitState.autopilot_on, Color(0.58, 0.78, 0.68), AUTO_RECT.has_point(mouse_pos))
	var sleep_label := "wake [z]" if TransitState.is_sleeping else "nap [z]"
	_draw_sill_switch(SLEEP_RECT, sleep_label, TransitState.is_sleeping, Color(0.66, 0.56, 0.84), SLEEP_RECT.has_point(mouse_pos))
	
	## engine temp stuff and gauge stuff for being awake focus
	var temp_col := Color(0.54, 0.62, 0.70)
	if TransitState.overheated or TransitState.engine_heat > 72.0:
		temp_col = crimson
	
	var temp_label := "engine temp"
	if TransitState.overheated:
		temp_label += " [overheatttttt]"
	
	draw_string(font, Vector2(516.0, 656.0), temp_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, temp_col)
	var label_w: float = font.get_string_size(temp_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	_draw_heat_arrows(Vector2(516.0 + label_w + 8.0, 654.0), TransitState.last_heat_rate, temp_col)
	_draw_segmented_bar(Rect2(516.0, 663.0, 196.0, 7.0), TransitState.engine_heat / 100.0, temp_col)
	
	var sleepy: bool = TransitState.focus < 45.0
	var awake_col := Color(0.54, 0.62, 0.70)
	var awake_label := "awake"
	if sleepy:
		awake_col = crimson.lerp(Color(1.0, 0.62, 0.60), pulse)
		awake_label = "awake [eat your... your 5 seeds, its not much okay?]"
	
	draw_string(font, Vector2(516.0, 688.0), awake_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, awake_col)
	_draw_segmented_bar(Rect2(516.0, 693.0, 196.0, 7.0), TransitState.focus / 100.0, awake_col)
	
	## Pomegranate sill stuff
	var p_center := POMEG_HIT_RECT.get_center()
	var has_fruit: bool = TransitState.pomegranates_whole > 0
	var need_crack: bool = (TransitState.arils_left == 0 and has_fruit)
	
	if POMEG_HIT_RECT.has_point(mouse_pos) and has_fruit:
		draw_rect(POMEG_HIT_RECT, Color(1.0, 1.0, 1.0, 0.06))
	if sleepy and need_crack:
		draw_rect(POMEG_HIT_RECT, Color(crimson.r, crimson.g, crimson.b, 0.25 + 0.35 * pulse), false, 1.5)
	
	if pomegranate_texture != null:
		var tex_size: Vector2 = pomegranate_texture.get_size()
		var scale_f: float  = 52.0 / maxf(tex_size.x, tex_size.y)
		var draw_sz: Vector2 = tex_size * scale_f
		var tex_alpha: float = 1.0 if has_fruit else 0.28
		draw_texture_rect(pomegranate_texture, Rect2(p_center - draw_sz * 0.5, draw_sz), false, Color(1.0, 1.0, 1.0, tex_alpha))
	else:
		var p_col := crimson if has_fruit else Color(0.20, 0.16, 0.18)
		draw_circle(p_center + Vector2(0.0, 3.0), 19.0, p_col)
		draw_rect(Rect2(p_center.x - 4.0, p_center.y - 21.0, 8.0, 6.0), p_col)
	
	var pom_label := "x%d %s" % [TransitState.pomegranates_whole, "crack [p]" if need_crack else "[p]"]
	var pom_label_col := awake_col if (sleepy and need_crack) else text_col
	draw_string(font, Vector2(POMEG_HIT_RECT.position.x + 2.0, 712.0), pom_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, pom_label_col)
	
	## arils tray 
	var has_seeds: bool = TransitState.arils_left > 0
	if SEEDS_HIT_RECT.has_point(mouse_pos) and (has_seeds or has_fruit):
		draw_rect(SEEDS_HIT_RECT, Color(1.0, 1.0, 1.0, 0.06))
	if sleepy and has_seeds:
		draw_rect(SEEDS_HIT_RECT, Color(crimson.r, crimson.g, crimson.b, 0.25 + 0.35 * pulse), false, 1.5)
	
	var seeds_label := "eat [e] / +awake" if has_seeds else "seeds (crack first)"
	var seeds_label_col := awake_col if (sleepy and has_seeds) else text_col
	draw_string(font, Vector2(SEEDS_HIT_RECT.position.x + 6.0, 656.0), seeds_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, seeds_label_col)
	
	for i in range(5):
		var sc := Vector2(SEEDS_HIT_RECT.position.x + 18.0 + float(i) * 26.0, 680.0)
		var active: bool = i < TransitState.arils_left
		if aril_seed_texture != null:
			var seed_alpha: float = 0.95 if active else 0.18
			draw_texture_rect(aril_seed_texture, Rect2(sc - Vector2(8.0, 8.0), Vector2(16.0, 16.0)), false, Color(1.0, 1.0, 1.0, seed_alpha))
		else:
			draw_circle(sc, 6.0, crimson if active else Color(0.14, 0.16, 0.20))
	
	## popup stuff
	for pop in _popups:
		var a: float = clampf(pop["life"] / 1.1, 0.0, 1.0)
		var c: Color = pop["col"]
		draw_string(font, pop["pos"], pop["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(c.r, c.g, c.b, a))

func _draw_segmented_bar(rect: Rect2, ratio: float, fill_col: Color, segments: int = 14) -> void:
	var gap: float = 2.0
	var seg_w: float = (rect.size.x - gap * float(segments - 1)) / float(segments)
	var clamped: float = clampf(ratio, 0.0, 1.0)
	for i in range(segments):
		var threshold: float = float(i) / float(segments)
		var lit: bool = clamped > threshold + 0.01
		var seg_rect := Rect2(rect.position.x + float(i) * (seg_w + gap), rect.position.y, seg_w, rect.size.y)
		draw_rect(seg_rect, fill_col if lit else Color(0.10, 0.13, 0.17))

func _draw_heat_arrows(pos: Vector2, rate: float, col: Color) -> void:
	if rate > 12.0:
		for k in range(2):
			var ox := pos + Vector2(float(k) * 9.0, 0.0)
			draw_colored_polygon(PackedVector2Array([ox + Vector2(3.5, -4.0), ox + Vector2(7.0, 3.0), ox + Vector2(0.0, 3.0)]), col)
	elif rate > 0.5:
		draw_colored_polygon(PackedVector2Array([pos + Vector2(3.5, -4.0), pos + Vector2(7.0, 3.0), pos + Vector2(0.0, 3.0)]), col)
	elif rate < -1.0 and TransitState.engine_heat > 1.0:
		draw_colored_polygon(PackedVector2Array([pos + Vector2(0.0, -3.0), pos + Vector2(7.0, -3.0), pos + Vector2(3.5, 4.0)]), col)

func _draw_sill_switch(rect: Rect2, label: String, active: bool, active_col: Color, hovered: bool) -> void:
	var font := TransitState.UI_FONT
	
	var bg := Color(0.06, 0.08, 0.11)
	var border := Color(0.20, 0.26, 0.32)
	var text_col := Color(0.62, 0.70, 0.78)
	var led_col := Color(0.16, 0.20, 0.25)
	
	if active:
		bg = Color(active_col.r, active_col.g, active_col.b, 0.24)
		border = active_col
		led_col = active_col
	elif hovered:
		bg = Color(0.10, 0.13, 0.17)
		border = Color(0.38, 0.46, 0.54)
	
	draw_rect(rect, bg)
	draw_rect(rect, border, false, 1.5)
	draw_circle(Vector2(rect.position.x + 12.0, rect.get_center().y), 3.0, led_col)
	draw_string(font, rect.position + Vector2(21.0, 21.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, text_col)
