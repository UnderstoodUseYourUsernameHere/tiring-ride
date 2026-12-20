extends Node2D

@onready var world_viewport: Node2D = $WorldViewport
@onready var glass_shader_rect: ColorRect = $GlassShaderRect
@onready var route_director: Node = $RouteDirector
@onready var window_etching: Node2D = $WindowEtching

var sway_time: float = 0.0
var wind_scroll_accum: float = 0.0

func _ready() -> void:
	TransitState.drive_started = true
	window_etching.chart_completed.connect(_on_chart_completed)

func _on_chart_completed(chart_index: int) -> void:
	TransitState.apply_navigation_fix(chart_index)

func _process(delta: float) -> void:
	sway_time += delta * (1.2 + TransitState.current_speed * 0.04)
	wind_scroll_accum += delta * (TransitState.current_speed * 0.05 + TransitState.wind_intensity)
	
	var strain_shudder: float = sin(sway_time * 34.0) * TransitState.engine_strain * 2.2
	var micro_road_hum: float = sin(sway_time * 3.2) * 0.35 + strain_shudder
	var grade_offset_y: float = TransitState.road_grade_degrees * 6.8
	var pivot := Vector2(640.0, 360.0)
	var target_rot: float = deg_to_rad(TransitState.road_grade_degrees * 1.45)
	
	world_viewport.transform = Transform2D(target_rot, pivot + Vector2(0.0, micro_road_hum + grade_offset_y)) * Transform2D(0.0, -pivot)
	
	var mat := glass_shader_rect.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("fog_density", TransitState.fog_density)
		mat.set_shader_parameter("wind_scroll", wind_scroll_accum)
		mat.set_shader_parameter("drowsiness", clampf((45.0 - TransitState.focus) / 45.0, 0.0, 1.0))
		mat.set_shader_parameter("dream_amount", TransitState.dream_blend)
		mat.set_shader_parameter("haze_color", TransitState.get_horizon_color())

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (TransitState.trip_complete or TransitState.trip_failed) and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER):
			_restart()
		elif event.keycode == KEY_F1:
			route_director.debug_jump_next_segment()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_4:
			TransitState.set_gear(event.keycode - KEY_0)
		elif event.keycode == KEY_UP:
			TransitState.shift_gear(1)
			TransitState.is_sleeping = false
			TransitState.autopilot_on = false
		elif event.keycode == KEY_DOWN:
			TransitState.shift_gear(-1)
			TransitState.is_sleeping = false
			TransitState.autopilot_on = false

func _restart() -> void:
	TransitState.restart_trip()
	route_director.reset()
	window_etching.reset_all()
