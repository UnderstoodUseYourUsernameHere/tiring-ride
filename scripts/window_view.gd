extends Node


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
			
