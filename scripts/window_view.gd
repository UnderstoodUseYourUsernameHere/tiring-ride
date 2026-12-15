extends Node2D

@onready var world_viewport: Node2D = $WorldViewport
@onready var glass_shader_rect: ColorRect = $GlassShaderRect

var sway_time: float = 0.0
var wind_scroll_accum: float = 0.0

func _process(delta: float) -> void:
	sway_time += delta * (1.2 + TransitState.current_speed * 0.04)
	wind_scroll_accum += delta * (TransitState.current_speed * 0.05 + TransitState.wind_intensity)
	
	var suspension_bob_y: float = sin(sway_time * 1.7) * 3.5 + cos(sway_time * 4.3) * 1.2
	var grade_offset_y: float = TransitState.road_grade_degrees * 6.0
	var pivot := Vector2(640.0, 360.0)
	var target_rot: float = deg_to_rad(-TransitState.road_grade_degrees * 0.85 + sin(sway_time * 0.9) * 0.25)
	
	world_viewport.position = Vector2(0.0, suspension_bob_y + grade_offset_y)
	world_viewport.transform = Transform2D(target_rot, pivot + Vector2(0.0, suspension_bob_y + grade_offset_y)) * Transform2D(0.0, -pivot)
	
	var mat := glass_shader_rect.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("fog_density", TransitState.fog_density)
		mat.set_shader_parameter("wind_scroll", wind_scroll_accum)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			var next_phase := TransitState.Phase.HIGH_ALERT if TransitState.current_phase == TransitState.Phase.CALM_CRUISE else TransitState.Phase.CALM_CRUISE
			TransitState.set_phase(next_phase)
			print("Phase switched to: ", TransitState.Phase.keys()[next_phase], " | Target Fog: ", TransitState.target_fog_density)
		elif event.keycode == KEY_UP:
			TransitState.shift_gear(1)
			print("Gear: ", TransitState.current_gear)
		elif event.keycode == KEY_DOWN:
			TransitState.shift_gear(-1)
			print("Gear: ", TransitState.current_gear)
			
