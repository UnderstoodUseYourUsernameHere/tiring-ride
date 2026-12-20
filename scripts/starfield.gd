extends Node2D

@export var aril_star_texture: Texture2D
@export var aril_star_size: float = 16.0
var chart_cooldowns: Array[float] = [0.0, 0.0]

const BACKGROUND_STAR_COUNT: int = 52
const STAR_SEED: int = 99031

var charts: Array[Dictionary] = []
var background_stars: Array[Vector2] = []
var background_sizes: Array[float] = []

func _ready() -> void:
	_build_charts()
	_build_background_stars()

func _process(delta: float) -> void:
	for i in range(chart_cooldowns.size()):
		if chart_cooldowns[i] > 0.0:
			chart_cooldowns[i] = maxf(0.0, chart_cooldowns[i] - delta)
	queue_redraw()

func _build_charts() -> void:
	charts = [
		{
			"name": "TERRA ISLES",
			"points": [
				Vector2(208.0, 310.0),
				Vector2(316.0, 279.0),
				Vector2(408.0, 326.0),
				Vector2(521.0, 300.0),
				Vector2(616.0, 354.0)
			],
			"edges": [
				Vector2i(0, 1),
				Vector2i(1, 2),
				Vector2i(2, 3),
				Vector2i(3, 4)
			]
		},
		{
			"name": "HEDGEHOG QUEEN'S CROWN",
			"points": [
				Vector2(752.0, 390.0),
				Vector2(870.0, 375.0),
				Vector2(990.0, 393.0),
				Vector2(800.0, 297.0),
				Vector2(947.0, 295.0)
			],
			"edges": [
				Vector2i(0, 1),
				Vector2i(1, 2),
				Vector2i(0, 3),
				Vector2i(3, 1),
				Vector2i(1, 4),
				Vector2i(4, 2)
			]
		}
	]

func _build_background_stars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = STAR_SEED
	
	for i in range(BACKGROUND_STAR_COUNT):
		background_stars.append(
			Vector2(
				rng.randf_range(65.0, 1215.0),
				rng.randf_range(80.0, 420.0)
			)
		)
		background_sizes.append(rng.randf_range(0.8, 2.2))

func get_chart(chart_index: int) -> Dictionary:
	return charts[chart_index]

func get_star_world_position(chart_index: int, star_index: int) -> Vector2:
	var points: Array = charts[chart_index]["points"]
	return points[star_index]

func is_chart_cooling(chart_index: int) -> bool:
	return chart_cooldowns[chart_index] > 0.0

func start_cooldown(chart_index: int, duration: float = 45.0) -> void:
	chart_cooldowns[chart_index] = duration

func _draw() -> void:
	var night_visibility: float = clampf(
		TransitState.time_of_night * 5.0 + 0.25,
		0.0,
		1.0
	)
	night_visibility *= 1.0 - smoothstep(0.80, 0.98, TransitState.time_of_night)
	
	for i in range(background_stars.size()):
		var center: Vector2 = background_stars[i]
		var radius: float = background_sizes[i]
		
		draw_circle(
			center,
			radius,
			Color(0.68, 0.73, 0.81, 0.30 * night_visibility)
		)
	
	for chart_index in range(charts.size()):
		var points: Array = charts[chart_index]["points"]
		var mult: float = 0.35 if is_chart_cooling(chart_index) else 1.0
		for point in points:
			_draw_aril(point, night_visibility * mult)

func _draw_aril(center: Vector2, visibility: float) -> void:
	if aril_star_texture != null:
		var s := Vector2(aril_star_size, aril_star_size)
		draw_texture_rect(aril_star_texture, Rect2(center - s * 0.5, s), false, Color(1.0, 1.0, 1.0, visibility))
		return
	draw_circle(
		center, 
		11.0,
		Color(0.72, 0.15, 0.27, 0.12 * visibility)
	)
	
	var facet := PackedVector2Array([
		center + Vector2(0.0, -6.0),
		center + Vector2(5.0, -2.0),
		center + Vector2(4.0, 4.0),
		center + Vector2(-1.0, 7.0),
		center + Vector2(-5.0, 2.0)
	])
	
	draw_colored_polygon(
		facet,
		Color(0.78, 0.25, 0.34, 0.92 * visibility)
	)
	
	draw_circle(
		center + Vector2(-1.0, -1.0),
		2.0,
		Color(1.0, 0.81, 0.67, visibility)
	)
