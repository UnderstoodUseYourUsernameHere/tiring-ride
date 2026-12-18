extends Node2D

signal chart_completed(chart_index: int)

@onready var starfield: Node2D = $"../WorldViewport/Starfield"
@onready var mountain_manager: Node2D = $"../WorldViewport/MountainManager"

const GLASS_BOUNDS := Rect2(52.0, 44.0, 1176.0, 570.0)
const PICK_RADIUS: float = 22.0
const LINK_SAMPLES: int = 24
const CHART_PERKS: Array[String] = ["+MAP & +35KM", "+MAP & CLEAR FOG"]

var active_chart: int = -1
var selected_star: int = -1
var hover_chart: int = -1
var hover_star: int = -1
var drawn_edges: Array[Dictionary] = [{}, {}]
var completed_charts: Array[bool] = [false, false]
var completion_flash: Array[float] = [0.0, 0.0]

var feedback: String = ""
var feedback_seconds: float = 0.0

func reset_all() -> void:
	active_chart = -1
	selected_star = -1
	drawn_edges = [{}, {}]
	completed_charts = [false, false]
	completion_flash = [0.0, 0.0]
	for i in range(starfield.chart_cooldowns.size()):
		starfield.chart_cooldowns[i] = 0.0
	feedback = ""
	feedback_seconds = 0.0

func _process(delta: float) -> void:
	for i in range(completed_charts.size()):
		if completion_flash[i] > 0.0:
			completion_flash[i] = maxf(0.0, completion_flash[i] - delta)
		if completed_charts[i] and not starfield.is_chart_cooling(i):
			completed_charts[i] = false
			drawn_edges[i].clear()
	
	feedback_seconds = maxf(0.0, feedback_seconds - delta)
	_update_hover(get_local_mouse_position())
	queue_redraw()

func _update_hover(mouse_pos: Vector2) -> void:
	hover_chart = -1
	hover_star = -1
	if not GLASS_BOUNDS.has_point(mouse_pos):
		return
	
	var best_dist: float = PICK_RADIUS
	for c in range(starfield.charts.size()):
		var points: Array = starfield.get_chart(c)["points"]
		for i in range(points.size()):
			var sp: Vector2 = _star_screen_position(c, i)
			if not _is_visible_on_glass(sp):
				continue
			var d: float = mouse_pos.distance_to(sp)
			if d < best_dist:
				best_dist = d
				hover_chart = c
				hover_star = i

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			if active_chart != -1 and not completed_charts[active_chart]:
				drawn_edges[active_chart].clear()
			selected_star = -1
			active_chart = -1
			get_viewport().set_input_as_handled()
		return
	
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			selected_star = -1
			active_chart = -1
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_handle_click(mb.position)

func _handle_click(screen_position: Vector2) -> void:
	if not GLASS_BOUNDS.has_point(screen_position):
		return
	
	_update_hover(screen_position)
	if hover_star == -1:
		selected_star = -1
		active_chart = -1
		return
	
	if starfield.is_chart_cooling(hover_chart):
		_set_feedback("Its already locked in man, its gonna be ready in %ds" % ceili(starfield.chart_cooldowns[hover_chart]))
		return
	
	if selected_star == -1 or hover_chart != active_chart:
		active_chart = hover_chart
		selected_star = hover_star
		return
	
	if hover_star == selected_star:
		selected_star = -1
		return
	
	var edge := _canonical(selected_star, hover_star)
	var chart: Dictionary = starfield.get_chart(active_chart)
	if not _is_valid_edge(chart, edge):
		selected_star = hover_star
		_set_feedback("FOLLOW THE DAMN DOTTED LINES, CJ!")
		return
	
	if drawn_edges[active_chart].has(edge):
		selected_star = hover_star
		return
	
	var start_sp: Vector2 = _star_screen_position(active_chart, selected_star)
	var end_sp: Vector2 = _star_screen_position(active_chart, hover_star)
	if not _link_is_visible(start_sp, end_sp):
		_set_feedback("THE RIDGE BLOCKS THE STAR GENIUS! WAIT OR BRAKE [B]")
		return
	
	drawn_edges[active_chart][edge] = true
	selected_star = hover_star
	
	var target_edges: Array = chart["edges"]
	if drawn_edges[active_chart].size() == target_edges.size() and not completed_charts[active_chart]:
		completed_charts[active_chart] = true
		completion_flash[active_chart] = 1.4
		selected_star = -1
		chart_completed.emit(active_chart)
		starfield.start_cooldown(active_chart, 45.0)

func _canonical(a: int, b: int) -> Vector2i:
	return Vector2i(mini(a, b), maxi(a, b))

func _is_valid_edge(chart: Dictionary, edge: Vector2i) -> bool:
	for candidate in chart["edges"]:
		var te: Vector2i = candidate
		if _canonical(te.x, te.y) == edge:
			return true
	return false

func _star_screen_position(chart_index: int, star_index: int) -> Vector2:
	return to_local(starfield.to_global(starfield.get_star_world_position(chart_index, star_index)))

func _is_visible_on_glass(screen_position: Vector2) -> bool:
	if not GLASS_BOUNDS.has_point(screen_position):
		return false
	var ext: Vector2 = starfield.to_local(to_global(screen_position))
	for layer in mountain_manager.layers:
		if ext.y >= layer.get_elevation_at_screen_x(ext.x):
			return false
	return true

func _link_is_visible(a: Vector2, b: Vector2) -> bool:
	for i in range(LINK_SAMPLES + 1):
		if not _is_visible_on_glass(a.lerp(b, float(i) / float(LINK_SAMPLES))):
			return false
	return true

func _set_feedback(message: String) -> void:
	feedback = message
	feedback_seconds = 2.6

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var bearing_low: bool = TransitState.course_bearing < 60.0
	var focus_chart: int = hover_chart if hover_chart != -1 else active_chart
	
	for c in range(starfield.charts.size()):
		var chart: Dictionary = starfield.get_chart(c)
		var edges: Array = chart["edges"]
		var cooling: bool = starfield.is_chart_cooling(c)
		var show_guides: bool = (c == focus_chart or bearing_low) and not cooling
		
		## Dotted line things, maybe need adjust
		if show_guides:
			var guide_alpha: float = 0.28 if c == focus_chart else 0.14
			var guide_col := Color(0.86, 0.72, 0.68, guide_alpha)
			for candidate in edges:
				var e: Vector2i = candidate
				if drawn_edges[c].has(_canonical(e.x, e.y)):
					continue
				draw_dashed_line(_star_screen_position(c, e.x), _star_screen_position(c, e.y), guide_col, 1.0, 5.0)
		
		## Line stuff but when completed
		for candidate in edges:
			var e: Vector2i = candidate
			if not drawn_edges[c].has(_canonical(e.x, e.y)):
				continue
			_draw_visible_link(_star_screen_position(c, e.x), _star_screen_position(c, e.y), completion_flash[c], cooling)
		
		## Star stuff for highest star in constel
		var pts: Array = chart["points"]
		var top_pt := Vector2(0.0, 9999.0)
		var sum_x: float = 0.0
		for i in range(pts.size()):
			var sp: Vector2 = _star_screen_position(c, i)
			sum_x += sp.x
			if sp.y < top_pt.y:
				top_pt = sp
		var label_pos := Vector2(sum_x / float(pts.size()) -  72.0, maxf(108.0, top_pt.y - 22.0))
		var label_text: String = "%s · %s" % [str(chart["name"]), ("Ready %ds" % ceili(starfield.chart_cooldowns[c])) if cooling else CHART_PERKS[c]]
		var label_alpha: float = 0.28 if cooling else (0.78 if (c == focus_chart or bearing_low) else 0.42)
		draw_string(font, label_pos, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color(0.76, 0.84, 0.90, label_alpha))
	
	## Line from cursor when drawing the star stuff
	if selected_star != -1 and active_chart != -1:
		var sel_pos: Vector2 = _star_screen_position(active_chart, selected_star)
		if _is_visible_on_glass(sel_pos):
			draw_arc(sel_pos, 13.0, 0.0, TAU, 24, Color(1.0, 0.78, 0.56, 0.95), 1.5)
			var target_pos: Vector2 = get_local_mouse_position()
			var snapping: bool = (hover_chart == active_chart and hover_star != -1 and hover_star != selected_star)
			if snapping:
				target_pos = _star_screen_position(hover_chart, hover_star)
			var clear: bool = _link_is_visible(sel_pos, target_pos)
			var line_col := Color(0.95, 0.80, 0.68, 0.65 if snapping else 0.38) if clear else Color(0.80, 0.30, 0.32,0.48)
			draw_dashed_line(sel_pos, target_pos, line_col, 1.5, 6.0)
	
	## Hover when cursor is over stars
	if hover_star != -1 and not (hover_chart == active_chart and hover_star == selected_star):
		var hp: Vector2 = _star_screen_position(hover_chart, hover_star)
		draw_arc(hp, 11.0, 0.0, TAU, 20, Color(0.82, 0.88, 0.94, 0.65), 1.0)
	
	if feedback_seconds > 0.0:
		var a: float = clampf(feedback_seconds, 0.0, 1.0)
		draw_string(font, Vector2(68.0, 594.0), feedback, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Color(1.0, 0.72, 0.64, a))

func _draw_visible_link(start_screen: Vector2, end_screen: Vector2, flash: float, cooling: bool) -> void:
	var base_alpha: float = 0.26 if cooling else 0.78
	var clear_col := Color(0.95, 0.73, 0.68, base_alpha).lerp(Color(1.0, 0.96, 0.86, 1.0), clampf(flash, 0.0, 1.0))
	var blocked_col := Color(0.51, 0.61, 0.68, 0.14)
	for i in range(LINK_SAMPLES):
		var a: Vector2 = start_screen.lerp(end_screen, float(i) / float(LINK_SAMPLES))
		var b: Vector2 = start_screen.lerp(end_screen, float (i + 1) / float(LINK_SAMPLES))
		var clear: bool = _is_visible_on_glass((a + b) * 0.5)
		draw_line(a, b, clear_col if clear else blocked_col, 2.0 if clear else 1.0)
