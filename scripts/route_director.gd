extends Node

enum Stage { CRUISE, FORECAST, PASS }
enum Hazard { ESCARPMENT_CLIMB, CANYON_DESCENT, VALLEY_FOG }

var stage: Stage = Stage.CRUISE
var current_hazard: Hazard = Hazard.ESCARPMENT_CLIMB
var timer: float = 14.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 144509
	_start_cruise(14.0)

func _process(delta: float) -> void:
	if TransitState.trip_complete:
		TransitState.upcoming_forecast = ""
		return
	timer -= delta
	if timer > 0.0:
		return
	
	match stage:
		Stage.CRUISE:
			_start_forecast()
		Stage.FORECAST:
			_start_pass()
		Stage.PASS:
			_start_cruise(rng.randf_range(20.0, 30.0))

func _start_cruise(duration: float) -> void:
	stage = Stage.CRUISE
	TransitState.upcoming_forecast = ""
	TransitState.set_phase(TransitState.Phase.CALM_CRUISE)
	TransitState.target_grade_degrees = 0.0
	TransitState.target_fog_density = 0.58
	timer = duration

func _start_forecast() -> void:
	stage = Stage.FORECAST
	current_hazard = rng.randi_range(0, 2) as Hazard
	match current_hazard:
		Hazard.ESCARPMENT_CLIMB:
			TransitState.upcoming_forecast = "AHEAD: STEEP CLIMB (+8.5°) -> DOWNSHIFT TO SECOND GEAR"
			TransitState.target_grade_degrees = 2.2
		Hazard.CANYON_DESCENT:
			TransitState.upcoming_forecast = "AHEAD: STEEP DESCENT (-7.5°) -> USE ENGINE BREAKING VIA GEAR 2"
			TransitState.target_grade_degrees = -2.0
		Hazard.VALLEY_FOG:
			TransitState.upcoming_forecast = "AHEAD: HEAVY VALLEY FOG -> MAKE SURE YOUR BEARINGS TELL TRUE"
			TransitState.target_fog_density = 0.76
	timer = 7.0

func _start_pass() -> void:
	stage = Stage.PASS
	TransitState.upcoming_forecast = ""
	TransitState.set_phase(TransitState.Phase.HIGH_ALERT)
	match current_hazard:
		Hazard.ESCARPMENT_CLIMB:
			TransitState.target_grade_degrees = 8.5
			TransitState.target_fog_density = 0.72
		Hazard.CANYON_DESCENT:
			TransitState.target_grade_degrees = -7.5
			TransitState.target_fog_density = 0.66
		Hazard.VALLEY_FOG:
			TransitState.target_grade_degrees = 2.0
			TransitState.target_fog_density = 0.92
	timer = rng.randf_range(18.0, 25.0)

func skip_to_next_pass() -> void:
	if stage == Stage.PASS:
		current_hazard = ((int(current_hazard) + 1) % 3) as Hazard
	_start_pass() 
