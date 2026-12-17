extends Node2D

signal chart_completed(chart_index: int)

@onready var starfield: Node2D = $"../WorldViewport/Starfield"
@onready var mountain_manager: Node2D = $"../WorldViewport/MountainManager"

const GLASS_BOUNDS := Rect2(52.0, 44.0, 1176.0, 570.0)
const PICK_RADIUS: float = 18.0
const LINK_SAMPLES: int = 28

var active_chart: int = 0
var selected_star: int = -1
var drawn_edges: Array[Dictionary] = [{}, {}]
var completed_charts: Array[bool] = [false, false]

var feedback: String = "CLICK TWO POMEGRANATE STARS TO ETCH A ROUTE"
var feedback_seconds: float = 0.0

func _process(delta: float) -> void:
	for i in range(completed_charts.size()):
		if completed_charts[i] and not starfield.is_chart_cooling(i):
			completed_charts[i] = false
			drawn_edges[i].clear()
	
	feedback_seconds = maxf(0.0, feedback_seconds - delta)
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB:
			active_chart = (active_chart + 1) % starfield.charts.size()
			selected_star = -1
			_set_feedback("MAP: " + str(starfield.get_chart(active_chart)["name"]))
			get_viewport().set_input_as_handled()
		
		elif event.keycode == KEY_R:
			if not completed_charts[active_chart]:
				drawn_edges[active_chart].clear()
			selected_star = -1
			_set_feedback("UNFINISHED LINES CLEARED")
			get_viewport().set_input_as_handled()
	
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_handle_click(event.position)

func _handle_click(screen_position: Vector2) -> void:
	if not GLASS_BOUNDS.has_point(screen_position):
		return
	
	if starfield.is_chart_cooling(active_chart):
		_set_feedback("FIX ACTIVE (%ds) -> PRESS TAB FOR THE NEXT CHART" % ceili(starfield.chart_cooldowns[active_chart]))
		return
	
	var nearest_index: int = -1
	var nearest_distance: float = PICK_RADIUS
	var chart: Dictionary = starfield.get_chart(active_chart)
	var points: Array = chart["points"]
	
	for i in range(points.size()):
		var star_screen: Vector2 = _star_screen_position(active_chart, i)
		
		if not _is_visible_on_glass(star_screen):
			continue
		
		var distance: float = screen_position.distance_to(star_screen)
		
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_index = i
	
	if nearest_index == -1:
		selected_star = -1
		return
	
	if selected_star == -1:
		selected_star = nearest_index
		_set_feedback("STAR SELECTED - CONNECT IT TO ITS NEIGHBOR")
		return
	
	if selected_star == nearest_index:
		selected_star = -1
		_set_feedback("SELECTION CLEARED")
		return
	
	var edge := Vector2i(
		mini(selected_star, nearest_index),
		maxi(selected_star, nearest_index)
	)
	
	var allowed: bool = false
	var target_edges: Array = chart["edges"]
	
	for target in target_edges:
		var target_edge: Vector2i = target
		var canonical := Vector2i(
			mini(target_edge.x, target_edge.y),
			maxi(target_edge.x, target_edge.y)
		)
		
		if edge == canonical:
			allowed = true
			break
	
	if not allowed:
		selected_star = nearest_index
		_set_feedback("THOSE STARS ARENT NEIGHBORS")
		return
	
	var start_screen: Vector2 = _star_screen_position(active_chart, selected_star)
	var end_screen: Vector2 = _star_screen_position(active_chart, nearest_index)
	
	if not _link_is_visible(start_screen, end_screen):
		selected_star = nearest_index
		_set_feedback("RIDGE IS BLOCKING THE GLASS - WAIT FOR A CLEARER VIEW")
		return
	
	drawn_edges[active_chart][edge] = true
	selected_star = nearest_index
	_set_feedback("ROUTE ETCHED")
	
	if drawn_edges[active_chart].size() == target_edges.size():
		if not completed_charts[active_chart]:
			completed_charts[active_chart] = true
			_set_feedback("CONSTELLATION FOUND: " + str(chart["name"]))
			chart_completed.emit(active_chart)
			starfield.start_cooldown(active_chart, 45.0)

func _star_screen_position(chart_index: int, star_index: int) -> Vector2:
	var world_position: Vector2 = starfield.get_star_world_position(
		chart_index,
		star_index
	)
	
	return to_local(starfield.to_global(world_position))

func _is_visible_on_glass(screen_position: Vector2) -> bool:
	if not GLASS_BOUNDS.has_point(screen_position):
		return false
	
	var exterior_position: Vector2 = starfield.to_local(to_global(screen_position))
	for layer in mountain_manager.layers:
		if exterior_position.y >= layer.get_elevation_at_screen_x(
			exterior_position.x
		):
			return false
	return true

func _link_is_visible(start_screen: Vector2, end_screen: Vector2) -> bool:
	for i in range(LINK_SAMPLES + 1):
		var fraction: float = float(i) / float(LINK_SAMPLES)
		var sample: Vector2 = start_screen.lerp(end_screen, fraction)
		
		if not _is_visible_on_glass(sample):
			return false
	return true

func _set_feedback(message: String) -> void:
	feedback = message
	feedback_seconds = 3.0

func _draw() -> void:
	for chart_index in range(starfield.charts.size()):
		var chart: Dictionary = starfield.get_chart(chart_index)
		var edges: Array = chart["edges"]
		
		for candidate in edges:
			var edge: Vector2i = candidate
			var canonical := Vector2i(
				mini(edge.x, edge.y),
				maxi(edge.x, edge.y)
			)
			
			if not drawn_edges[chart_index].has(canonical):
				continue
			
			var start_screen: Vector2 = _star_screen_position(chart_index, edge.x)
			var end_screen: Vector2 = _star_screen_position(chart_index, edge.y)
			_draw_visible_link(start_screen, end_screen)
	
	if selected_star != -1:
		var selected_position: Vector2 = _star_screen_position(active_chart, selected_star)
		if _is_visible_on_glass(selected_position):
			draw_arc(
				selected_position,
				13.0,
				0.0,
				TAU,
				24,
				Color(1.0, 0.77, 0.55, 0.95),
				1.5
			)
	
	var font := ThemeDB.fallback_font
	var active: Dictionary = starfield.get_chart(active_chart)
	var progress: int = drawn_edges[active_chart].size()
	var total: int = (active["edges"] as Array).size()
	
	var heading: String = "WINDOW MAP: %s  |  %d/%d LINKS  |  TAB: SWITCH  R: CLEAR" % [
		str(active["name"]),
		progress,
		total
	]
	draw_string(
		font,
		Vector2(70.0, 595.0),
		heading,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		15,
		Color(0.78, 0.85, 0.91, 0.85)
	)
	if feedback_seconds > 0.0:
		draw_string(
			font, 
			Vector2(70.0, 573.0),
			feedback,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			14,
			Color(1.0, 0.70, 0.63, 0.95)
		)

func _draw_visible_link(start_screen: Vector2, end_screen: Vector2) -> void:
	for i in range(LINK_SAMPLES):
		var a: Vector2 = start_screen.lerp(
			end_screen,
			float(i) / float(LINK_SAMPLES)
		)
		var b: Vector2 = start_screen.lerp(
			end_screen,
			float(i + 1) / float(LINK_SAMPLES)
		)
		var midpoint: Vector2 = (a + b) * 0.5
		var clear: bool = _is_visible_on_glass(midpoint)
		
		draw_line(
			a,
			b,
			Color(0.95, 0.73, 0.68, 0.75) if clear else Color(0.51, 0.61, 0.68, 0.17),
			2.0 if clear else 1.0
		)
