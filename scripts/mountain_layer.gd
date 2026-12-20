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
	rng.seed = seed_val + layer_index * 7918
	
	var coarse := PackedVector2Array()
	var x: float = 0.0
	var start_y: float = base_y - amplitude * 0.05
	coarse.append(Vector2(x, start_y))
	
	while x < tile_width - 1050.0:
		var basin_steps: int = rng.randi_range(2, 3)
		for _b in range(basin_steps):
			x += rng.randf_range(65.0, 135.0)
			coarse.append(Vector2(x, base_y - amplitude * rng.randf_range(0.02, 0.11)))
		
		var peak_h: float = amplitude * rng.randf_range(0.46, 1.0)
		var summit_y: float = base_y - peak_h
		var style: int = rng.randi_range(0, 2)
		
		x += rng.randf_range(45.0, 95.0)
		coarse.append(Vector2(x, base_y - peak_h * rng.randf_range(0.22, 0.38)))
		x += rng.randf_range(35.0, 80.0)
		coarse.append(Vector2(x, base_y - peak_h * rng.randf_range(0.55, 0.76)))
		x += rng.randf_range(30.0, 70.0)
		coarse.append(Vector2(x, summit_y))
		
		if style == 0:
			x += rng.randf_range(70.0, 165.0)
			coarse.append(Vector2(x, summit_y + rng.randf_range(-3.0, 4.0)))
		elif style == 1:
			x += rng.randf_range(35.0, 70.0)
			coarse.append(Vector2(x, summit_y + peak_h * rng.randf_range(0.16, 0.32)))
			x += rng.randf_range(40.0, 85.0)
			coarse.append(Vector2(x, base_y - peak_h * rng.randf_range(0.68, 0.94)))
		else:
			x += rng.randf_range(45.0, 90.0)
			coarse.append(Vector2(x, summit_y + peak_h * rng.randf_range(0.10, 0.22)))
		
		x += rng.randf_range(28.0, 60.0)
		coarse.append(Vector2(x, base_y - peak_h * rng.randf_range(0.32, 0.50)))
		x += rng.randf_range(45.0, 95.0)
		coarse.append(Vector2(x, base_y - peak_h * rng.randf_range(0.10, 0.20)))
	
	while x < tile_width - 140.0:
		x = minf(x + rng.randf_range(70.0, 120.0), tile_width - 60.0)
		coarse.append(Vector2(x, base_y - amplitude * rng.randf_range(0.03, 0.09)))
	coarse.append(Vector2(tile_width, start_y))
	
	var min_seg: float = lerpf(9.0, 20.0, depth_ratio)
	for _pass in range(3):
		var refined := PackedVector2Array()
		for i in range(coarse.size() - 1):
			var p0: Vector2 = coarse[i]
			var p1: Vector2 = coarse[i + 1]
			refined.append(p0)
			var dx: float = p1.x - p0.x
			if dx > min_seg:
				var t: float = rng.randf_range(0.38, 0.62)
				var mx: float = lerpf(p0.x, p1.x, t)
				var my: float = lerpf(p0.y, p1.y, t)
				var is_mesa_cap: bool = absf(p1.y - p0.y) < 6.0 and my < base_y - amplitude * 0.35
				var jitter: float = rng.randf_range(-2.2, 2.2) if is_mesa_cap else dx * rng.randf_range(-0.17, 0.15)
				my = clampf(my + jitter, base_y - amplitude * 1.06, base_y + 4.0)
				refined.append(Vector2(mx, my))
		refined.append(coarse[coarse.size() - 1])
		coarse = refined
	profile_points = coarse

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
		TransitState.get_horizon_color(),
		fog_factor
	)
	draw_colored_polygon(poly_pts, layer_color)
	
	var mist_top_y: float = base_y - amplitude * 0.06
	var mist_bot_y: float = base_y + 28.0
	var mist_alpha: float = clampf((1.0 - depth_ratio * 0.55) * TransitState.fog_density * 0.24, 0.0, 0.30)
	var haze := TransitState.get_horizon_color()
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
