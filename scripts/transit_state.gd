extends Node

signal alert_state_changed(is_alert: bool)
signal gear_changed(new_gear: int)

enum Phase { CALM_CRUISE, HIGH_ALERT }

const TARGET_DISTANCE_KM: float = 1000.0
const SKY_ZENITH_COLOR := Color(0.05, 0.07, 0.12)
const SKY_HORIZON_COLOR := Color(0.38, 0.48, 0.54)
const FOREGROUND_ROCK_COLOR := Color(0.07, 0.09, 0.13)

var distance_km: float = 0.0

## Cabin interior stuff
var current_speed: float = 28.0
var target_speed: float = 28.0
var current_gear: int = 3
var road_grade_degrees: float = 0.0
var target_grade_degrees: float = 0.0

## The atmosphere of the outside orsimilar
var current_phase: Phase = Phase.CALM_CRUISE
var fog_density: float = 0.65
var target_fog_density: float = 0.65
var time_of_night: float = 0.15
var wind_intensity: float = 0.2

func _process(delta: float) -> void:
	road_grade_degrees = lerpf(road_grade_degrees, target_grade_degrees, delta * 0.4)
	fog_density = lerpf(fog_density, target_fog_density, delta * 0.3)
	
	var gear_base_speeds: Array[float] = [0.0, 12.0, 22.0, 32.0, 44.0]
	var grade_penalty: float = road_grade_degrees * 1.4
	target_speed = clampf(gear_base_speeds[current_gear] - grade_penalty, 4.0, 55.0)
	current_speed = lerpf(current_speed, target_speed, delta * 0.8)
	
	distance_km += (current_speed * 15.0 / 1000.0) * delta
	time_of_night = clampf(distance_km / TARGET_DISTANCE_KM, 0.0, 1.0)

func set_phase(new_phase: Phase) -> void:
	if current_phase == new_phase:
		return
	
	current_phase = new_phase
	if current_phase == Phase.HIGH_ALERT:
		target_fog_density = 0.88
		target_grade_degrees = 6.5
		wind_intensity = 0.85
	else:
		target_fog_density = 0.62
		target_grade_degrees = 0.0
		wind_intensity = 0.2
	alert_state_changed.emit(current_phase == Phase.HIGH_ALERT)

func shift_gear(delta_gear: int) -> void:
	var next_gear := clampi(current_gear + delta_gear, 1, 4)
	if next_gear != current_gear:
		current_gear = next_gear
		gear_changed.emit(current_gear)
		
