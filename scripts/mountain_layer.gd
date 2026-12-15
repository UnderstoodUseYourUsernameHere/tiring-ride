class_name MountainLayer
extends Node2D

const SAMPLE_STEP: float = 140.0
const MIN_X: float = -220.0
const MAX_X: float = 1500.0
const BOTTOM_Y: float = 920.0

var layer_index: int = 0
var total_layers: int = 6
var depth_ratio: float = 0.0

var noise: FastNoiseLite
var scroll_offset: float = 0.0
var base_y: float = 400.0
var amplitude: float = 140.0
var parallax_speed_mult: float = 1.0
var ridge_roughness: float = 1.0

func setup(idx: int, count: int, seed_val: int) -> void:
	layer_index = idx
	total_layers = count
	depth_ratio = pow(float(idx) / float(count - 1), 1.65)
	
	noise = FastNoiseLite.new()
	noise.seed = seed_val + (idx * 7919)
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	noise.fractal_octaves = 4
	noise.fractal_lacunarity =  2.15
	noise.fractal_gain = 0.52
	noise.frequency = lerpf(0.0012, 0.0035, depth_ratio)
	
	base_y = lerpf(425.0, 545.0, depth_ratio)
	amplitude = lerpf(105.0, 42.0, depth_ratio)
	
	parallax_speed_mult = lerpf(0.025, 1.25, pow(depth_ratio, 2.1))
	ridge_roughness = lerpf(0.75, 1.05, depth_ratio)

func _process(delta: float) -> void:
	scroll_offset += TransitState.current_speed * parallax_speed_mult * delta
	queue_redraw()

func get_elevation_at_screen_x(screen_x: float) -> float:
	var sample_x: float = screen_x + scroll_offset
	var primary: float = noise.get_noise_1d(sample_x)
	var macro: float = noise.get_noise_1d(sample_x * 0.22 + 5000.0)
	var combined: float = (primary * 0.7 + macro * 0.3) * ridge_roughness
	return base_y - (combined * amplitude)

func _draw() -> void:
	var poly_pts := PackedVector2Array()
	var mist_pts := PackedVector2Array()
	var mist_cols := PackedColorArray()
	
	var x: float = MIN_X
	while x <= MAX_X:
		var y: float = get_elevation_at_screen_x(x)
		poly_pts.append(Vector2(x, y))
		x += SAMPLE_STEP
	
	poly_pts.append(Vector2(MAX_X, get_elevation_at_screen_x(MAX_X)))
	poly_pts.append(Vector2(MAX_X, BOTTOM_Y))
	poly_pts.append(Vector2(MIN_X, BOTTOM_Y))
	
	var fog_factor: float = clampf((1.0 - depth_ratio) * (0.72 + TransitState.fog_density * 0.32), 0.12, 0.92)
	var layer_color: Color = TransitState.FOREGROUND_ROCK_COLOR.lerp(TransitState.SKY_HORIZON_COLOR, fog_factor)
	
	var blue_haze_tint := Color(0.28, 0.36, 0.45)
	var mid_weight: float = sin(depth_ratio * PI) * 0.35
	layer_color = layer_color.lerp(blue_haze_tint, mid_weight)
	
	draw_colored_polygon(poly_pts, layer_color)
	
	var mist_top_y: float = base_y - amplitude * 0.05
	var mist_bottom_y: float = base_y + amplitude * 1.2
	var mist_alpha: float = clampf((1.0 - depth_ratio * 0.6) * TransitState.fog_density * 0.23, 0.0, 0.34)
	var mist_top_col := Color(TransitState.SKY_HORIZON_COLOR.r, TransitState.SKY_HORIZON_COLOR.g, TransitState.SKY_HORIZON_COLOR.b, 0.0)
	var mist_bot_col := Color(TransitState.SKY_HORIZON_COLOR.r, TransitState.SKY_HORIZON_COLOR.g, TransitState.SKY_HORIZON_COLOR.b, mist_alpha)
	
	mist_pts = PackedVector2Array([
		Vector2(MIN_X, mist_top_y),
		Vector2(MAX_X, mist_top_y),
		Vector2(MAX_X, mist_bottom_y),
		Vector2(MIN_X, mist_bottom_y)
	])
	mist_cols = PackedColorArray([mist_top_col, mist_top_col, mist_bot_col, mist_bot_col])
	draw_polygon(mist_pts, mist_cols)
