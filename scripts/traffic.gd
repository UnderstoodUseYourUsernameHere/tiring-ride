extends Node2D


@export var truck_texture: Texture2D
@export var car_texture: Texture2D

const PX_PER_M: float = 18.0
const LANE_Y: float = 620.0
const LEFT_EDGE: float = -360.0
const RIGHT_EDGE: float = 1640.0

var _vehicles: Array[Dictionary] = []
var _truck_wait: float = 6.0
var _car_wait: float = 14.0

func _ready() -> void:
	TransitState.trip_restarted.connect(_on_restart)

func _on_restart() -> void:
	_vehicles.clear()

func _spawn(is_truck: bool) -> void:
	var speed: float = -randf_range(20.0, 27.0) if is_truck else randf_range(15.0, 21.0)
	var rel: float = speed - TransitState.current_speed
	if absf(rel) < 3.0:
		return
	_vehicles.append({
		"truck": is_truck,
		"speed": speed,
		"x": RIGHT_EDGE - 10.0 if rel < 0.0 else LEFT_EDGE + 10.0
	})

func _process(delta: float) -> void:
	if TransitState.drive_started and not (TransitState.trip_complete or TransitState.trip_failed):
		_truck_wait -= delta
		_car_wait -= delta
		if _truck_wait <= 0.0:
			_truck_wait = randf_range(7.0, 18.0)
			_spawn(true)
		if _car_wait <= 0.0:
			_car_wait = randf_range(14.0, 28.0)
			if not TransitState.is_sleeping:
				_spawn(false)
	
	for i in range(_vehicles.size() - 1, -1, -1):
		var v: Dictionary = _vehicles[i]
		v["x"] += (v["speed"] - TransitState.current_speed) * PX_PER_M * delta
		if v["x"] < LEFT_EDGE or v["x"] > RIGHT_EDGE:
			_vehicles.remove_at(i)
	queue_redraw()

func _draw() -> void:
	var alpha: float = 1.0 - TransitState.dream_blend * 0.8
	var beam_alpha: float = (0.05 + TransitState.fog_density * 0.12) * alpha
	for v in _vehicles:
		var facing: float = -1.0 if v["speed"] < 0.0 else 1.0
		draw_set_transform(Vector2(v["x"], LANE_Y), 0.0, Vector2(facing, 1.0))
		if v["truck"]:
			_draw_truck(alpha, beam_alpha)
		else:
			_draw_car(alpha, beam_alpha)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_truck(alpha: float, beam_alpha: float) -> void:
	if truck_texture != null:
		var size: Vector2 = truck_texture.get_size() * (210.0 / truck_texture.get_size().x)
		draw_texture_rect(truck_texture, Rect2(-size.x * 0.5, -size.y, size.x, size.y), false, Color(1.0, 1.0, 1.0, alpha))
	else:
		var body := Color(0.05, 0.06, 0.08, alpha)
		draw_rect(Rect2(-105.0, -66.0, 150.0, 54.0), body)
		draw_rect(Rect2(52.0, -50.0, 46.0, 38.0), body)
		draw_rect(Rect2(-105.0, -14.0, 203.0, 6.0), body)
		for wx in [-80.0, -56.0, 74.0]:
			draw_circle(Vector2(wx, -9.0), 9.0, Color(0.02, 0.02, 0.03, alpha))
		for mx in [-98.0, -50.0, -2.0, 40.0]:
			draw_circle(Vector2(mx, -68.0), 1.6, Color(0.95, 0.60, 0.30, 0.8 * alpha))
	
	draw_colored_polygon(PackedVector2Array([
		Vector2(98.0, -24.0), Vector2(360.0, -52.0), Vector2(360.0, -2.0)
	]), Color(0.98, 0.88, 0.62, beam_alpha))
	draw_circle(Vector2(98.0, -24.0), 3.5, Color(1.0, 0.93, 0.74, 0.95 * alpha))

func _draw_car(alpha: float, beam_alpha: float) -> void:
	if car_texture != null:
		var size: Vector2 = car_texture.get_size() * (96.0 / car_texture.get_size().x)
		draw_texture_rect(car_texture, Rect2(-size.x * 0.5, -size.y, size.x, size.y), false, Color(1.0, 1.0, 1.0, alpha))
	else:
		var body := Color(0.06, 0.07, 0.10, alpha)
		draw_rect(Rect2(-46.0, -20.0, 92.0, 14.0), body)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-30.0, -20.0), Vector2(-18.0, -34.0), Vector2(20.0, -34.0), Vector2(34.0, -20.0)
		]), body)
		draw_circle(Vector2(-28.0, -6.0), 7.0, Color(0.02, 0.02, 0.03, alpha))
		draw_circle(Vector2(28.0, -6.0), 7.0, Color(0.02, 0.02, 0.03, alpha))
	draw_circle(Vector2(-46.0, 14.0), 2.2, Color(0.90, 0.20, 0.20, 0.9 * alpha))
	draw_colored_polygon(PackedVector2Array([
		Vector2(46.0, -13.0), Vector2(170.0, -26.0), Vector2(170.0, -2.0)
	]), Color(0.98, 0.86, 0.62, beam_alpha * 0.8))
	draw_circle(Vector2(46.0, -13.0), 2.5, Color(1.0, 0.93, 0.74, 0.9 * alpha))
