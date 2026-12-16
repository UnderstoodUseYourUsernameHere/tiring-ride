class_name MountainLayer
extends Node2D

const MIN_X: float = -240.0
const MAX_X: float = 1520.0
const BOTTOM_Y: float = 920.0

var layer_index: int = 0
var total_layers: int = 4
var depth_ratio: float = 0.0 # 0.0 is farthest and 1.0 is closest

var scroll_offset: float = .0
var base_y: float = 475.0
var amplitude: float = 160.0
var parallax_speed_mult: float = 0.03
var tile_width: float = 3600.0
var profile_points: PackedVector2Array = PackedVector2Array()

func setup(idx: int, count: int, seed_val: int) -> void:
	layer_index = idx
	total_layers = count
	depth_ratio = float(idx) / maxf(float(count - 1), 1.0)
	
	base_y = lerpf(475.0, 548.0, depth_ratio)
	amplitude = lerpf(162.0, 66.0, depth_ratio)
	parallax_speed_mult = lerpf(0.025, 0.95, pow(depth_ratio, 2.2))
	tile_width = lerpf(3800.0, 2600.0, depth_ratio)
	_build_profile(seed_val)

func _build_profile(seed_val: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + layer_index * 7919
	profile_points.clear()
	
	var x: float = 0.0
	profile_points.append(Vector2(x, base_y))
	
	while x < tile_width - 520.0:
		x += rng.randf_range(160.0, 380.0)
		profile_points.append(Vector2(x, base_y))
		
		var peak_h: float = amplitude * rng.randf_range(0.48, 1.0)
		var summit_y: float = base_y - peak_h
		
		x += rng.randf_range(70.0, 145.0)
		profile_points.append(Vector2(x, base_y - peak_h * rng.randf_range(0.28, 0.48)))
		x += rng.randf_range(55.0, 120.0)
		
		profile_points.append(Vector2(x, summit_y))
		
		var massif_style: float = rng.randf()
		if massif_style < 0.45:
			x += rng.randf_range(75.0, 175.0)
			profile_points.append(Vector2(x, summit_y + rng.randf_range(-4.0, 5.0)))
		else:
			x += rng.randf_range(45.0, 85.0)
			profile_points.append(Vector2(x, summit_y + peak_h * rng.randf_range(0.18, 0.36)))
			x += rng.randf_range(45.0, 95.0)
			profile_points.append(Vector2(x, base_y - peak_h * rng.randf_range(0.55, 0.88)))
		
		x += rng.randf_range(45.0, 95.0)
		profile_points.append(Vector2(x, base_y - peak_h * rng.randf_range(0.18, 0.32)))
		x += rng.randf_range(65.0, 130.0)
		profile_points.append(Vector2(x, base_y))
	
	profile_points.append(Vector2(tile_width, base_y))

func _process(delta: float) -> void:
	scroll_offset += TransitState.current_speed * parallax_speed_mult * delta
	queue_redraw()

func get_elevation_at_screen_x(screen_x: float) -> float:
	if profile_points.size() < 2:
		return base_y
	var local_x: float = fposmod(screen_x + scroll_offset, tile_width)
	var lo: int = 0
	var hi: int = profile_points.size() - 1
	while lo + 1 < hi:
		var mid: int = (lo + hi) >> 1
		if profile_points[mid].x <= local_x:
			lo = mid
		else:
			hi = mid
	
	var p0: Vector2 = profile_points[lo]
	var p1: Vector2 = profile_points[hi]
	var span: float = maxf(p1.x - p0.x, 0.001)
	return lerpf(p0.y, p1.y, (local_x - p0.x) / span)

func _draw() -> void:
	if profile_points.size() < 2:
		return
	
	var poly_pts := PackedVector2Array()
	poly_pts.append(Vector2(MIN_X, get_elevation_at_screen_x(MIN_X)))
	
	var world_min: float = MIN_X + scroll_offset
	var world_max: float = MAX_X + scroll_offset
	var first_tile: int = floori(world_min / tile_width)
	var last_tile: int = floori(world_max / tile_width)
	
	for tile in range(first_tile, last_tile + 1):
		var tile_origin: float = float(tile) * tile_width
		var start_i: int = 0 if tile == first_tile else 1
		for i in range(start_i, profile_points.size()):
			var wx: float = tile_origin + profile_points[i].x
			if wx <= world_min:
				continue
			if wx >= world_max:
				break
			poly_pts.append(Vector2(wx - scroll_offset, profile_points[i].y))
	
	poly_pts.append(Vector2(MAX_X, get_elevation_at_screen_x(MAX_X)))
	poly_pts.append(Vector2(MAX_X, BOTTOM_Y))
	poly_pts.append(Vector2(MIN_X, BOTTOM_Y))
	
	var fog_factor: float = clampf(
		(1.0 - depth_ratio) * (0.76 + TransitState.fog_density * 0.22) + TransitState.fog_density * 0.08,
		0.18,
		0.92
	)
	var layer_color: Color = TransitState.FOREGROUND_ROCK_COLOR.lerp(
		TransitState.SKY_HORIZON_COLOR,
		fog_factor
	)
	draw_colored_polygon(poly_pts, layer_color)
	
	var mist_top_y: float = base_y - amplitude * 0.30
	var mist_bot_y: float = base_y + 28.0
	var mist_alpha: float = clampf((1.0 - depth_ratio * 0.55) * TransitState.fog_density * 0.24, 0.0, 0.30)
	var haze := TransitState.SKY_HORIZON_COLOR
	draw_polygon(
		PackedVector2Array([
			Vector2(MIN_X, mist_top_y),
			Vector2(MAX_X, mist_top_y),
			Vector2(MAX_X, mist_bot_y),
			Vector2(MIN_X, mist_bot_y)
		]),
		PackedColorArray([
			Color(haze.r, haze.g, haze.b, 0.0),
			Color(haze.r, haze.g, haze.b, 0.0),
			Color(haze.r, haze.g, haze.b, mist_alpha),
			Color(haze.r, haze.g, haze.b, mist_alpha)
		])
	)
