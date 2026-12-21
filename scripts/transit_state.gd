extends Node

signal alert_state_changed(is_alert: bool)
signal gear_changed(new_gear: int)
signal trip_restarted

enum Phase { CALM_CRUISE, HIGH_ALERT }

const TARGET_DISTANCE_KM: float = 1000.0
const NIGHT_DURATION_SECONDS: float = 480.0
const SKY_ZENITH_COLOR := Color(0.05, 0.07, 0.12)
const SKY_HORIZON_COLOR := Color(0.38, 0.48, 0.54)
const FOREGROUND_ROCK_COLOR := Color(0.07, 0.09, 0.13)
const UI_FONT: Font = preload("res://assets/fonts/ATP-Pleasurize.woff2")


var distance_km: float = 0.0

var night_seconds_left: float = NIGHT_DURATION_SECONDS
var last_heat_rate: float = 0.0
var trip_failed: bool = false
var drive_started: bool = false
var debug_open: bool = false
var debug_freeze_clock: bool = false

## Cabin interior stuff
var current_speed: float = 28.0
var target_speed: float = 28.0
var current_gear: int = 3
var road_grade_degrees: float = 0.0
var target_grade_degrees: float = 0.0

## The atmosphere of the outside orsimilar
var current_phase: Phase = Phase.CALM_CRUISE
var fog_density: float = 0.54
var target_fog_density: float = 0.54
var time_of_night: float = 0.0
var wind_intensity: float = 0.2
var engine_heat: float = 15.0
var overheated: bool = false
var engine_strain: float = 0.0
var vent_open: bool = false
var brake_held: bool = false
var autopilot_on: bool = false
var is_sleeping: bool = false
var dream_blend: float = 0.0

var course_bearing: float = 100.0
var focus: float = 100.0
var fog_clear_timer: float = 0.0

var pomegranates_whole: int = 2
var arils_left: int = 0
var next_waystation_km: float = 250.0

var upcoming_forecast: String = ""
var status_banner: String = ""
var status_banner_timer: float = 0.0
var trip_complete: bool = false


func _process(delta: float) -> void:
	if not drive_started:
		return
	
	if status_banner_timer > 0.0:
		status_banner_timer = maxf(0.0, status_banner_timer - delta)
	if fog_clear_timer > 0.0:
		fog_clear_timer = maxf(0.0, fog_clear_timer - delta)
	
	road_grade_degrees = lerpf(road_grade_degrees, target_grade_degrees, delta * 0.55)
	var effective_fog: float = target_fog_density - (0.22 if fog_clear_timer > 0.0 else 0.0)
	fog_density = lerpf(fog_density, clampf(effective_fog, 0.20, 0.95), delta * 0.4)
	
	dream_blend = lerpf(dream_blend, 1.0 if is_sleeping else 0.0, delta * 2.5)
	if autopilot_on and not trip_complete and not trip_failed:
		if road_grade_degrees > 2.5 or road_grade_degrees < -2.5:
			set_gear(2)
		else:
			set_gear(3)
	
	var gear_base_speeds: Array[float] = [0.0, 11.0, 21.0, 33.0, 46.0]
	var raw_speed: float = gear_base_speeds[current_gear]
	var heat_rate: float = -6.0
	var target_strain: float = 0.0
	
	if road_grade_degrees > 2.5:
		var climb: float = (road_grade_degrees - 2.5) / 6.0
		match current_gear:
			1:
				raw_speed -= 1.5 * climb
				heat_rate = -8.0
			2:
				raw_speed -= 4.0 * climb
				heat_rate = -2.0
			3:
				raw_speed -= 19.0 * climb
				heat_rate = 10.0 * climb
				target_strain = 0.45 * climb
			4:
				raw_speed -= 37.0 * climb
				heat_rate = 22.0 * climb
				target_strain = 1.0 * climb
	
	elif road_grade_degrees < -2.5:
		var drop: float = (-road_grade_degrees - 2.5) / 5.0
		match current_gear:
			1:
				raw_speed += 3.0 * drop
				heat_rate = -6.0
			2:
				raw_speed += 4.5 * drop
				heat_rate = -4.0
			3:
				raw_speed += 8.0 * drop
				heat_rate = 4.0 * drop
				target_strain = 0.25 * drop
			4:
				raw_speed += 12.5 * drop
				heat_rate = 16.0 * drop
				target_strain = 0.85 * drop
	
	else:
		raw_speed -= road_grade_degrees * 1.2
		heat_rate = -5.5 if current_gear <= 3 else 3.2
	
	if vent_open:
		raw_speed *= 0.90
		heat_rate -= 13.0
	if brake_held:
		if raw_speed > 20.0:
			heat_rate += 3.0
		raw_speed *= 0.35
		target_strain *= 0.3
	if overheated:
		raw_speed *= 0.40
		target_strain = maxf(target_strain, 0.6)
	if focus < 35.0:
		raw_speed *= lerpf(0.72, 1.0, focus / 35.0)
	
	target_speed = clampf(raw_speed, 4.0, 62.0)
	current_speed = lerpf(current_speed, target_speed, delta * 1.2)
	engine_strain = lerpf(engine_strain, clampf(target_strain, 0.0, 1.0), delta * 4.0)
	last_heat_rate = heat_rate
	engine_heat = clampf(engine_heat + heat_rate * delta, 0.0, 100.0)
	if not overheated and engine_heat >= 100.0:
		overheated = true
		post_banner("ENGINE OVERHEATED - SHIFT TO G1/G2 & OPEN VENTS [V]")
	elif overheated and engine_heat <= 60.0:
		overheated = false
		post_banner("ENGINE NO LONGER OVERHEATING AND COOLED DOWN")
	
	if not trip_complete and not trip_failed:
		if not debug_freeze_clock:
			night_seconds_left = maxf(0.0, night_seconds_left - delta)
		if night_seconds_left <= 0.0:
			is_sleeping = false
			autopilot_on = false
			trip_failed = true
			post_banner("Reception of the Dawn off- Ahem, dawn broke and you ran out of fuel, sucks to suck bro", 15.0)
			return
		
		var heavy_fog_pull: float = 1.45 if fog_density > 0.80 else 0.0
		var sleep_drift: float = 0.55 if is_sleeping else 0.0
		var drift_rate: float = 0.35 + fog_density * 0.55 + heavy_fog_pull + sleep_drift
		course_bearing = maxf(0.0, course_bearing - drift_rate * delta)
		if is_sleeping:
			focus = minf(100.0, focus + 11.5 * delta)
			if focus >= 100.0:
				is_sleeping = false
				post_banner("woke up refreshed")
			elif overheated:
				is_sleeping = false
				post_banner("youre OVERHEATING, do something about it geniussssssss!")
		else:
			var hypnosis_rate: float = 0.80 + (0.65 if current_phase == Phase.CALM_CRUISE else 0.35) * fog_density
			focus = maxf(0.0, focus - hypnosis_rate * delta)
			if focus <= 0.0:
				focus = 22.0
				course_bearing = maxf(0.0, course_bearing - 22.0)
				current_speed *= 0.45
				engine_strain = 1.0
				post_banner("YOU DOZED OFFFFFF!!! LOSING SPEED, LOSING BEARING, LOSING MY MINDDDDD!")
		
		var route_efficiency: float = lerpf(0.38, 1.0, course_bearing / 100.0)
		distance_km = minf(TARGET_DISTANCE_KM, distance_km + (current_speed * 68.0 / 1000.0) * route_efficiency * delta)
		time_of_night = clampf(1.0 - (night_seconds_left / NIGHT_DURATION_SECONDS), 0.0, 1.0)
		
		if distance_km >= next_waystation_km and next_waystation_km < TARGET_DISTANCE_KM:
			pomegranates_whole += 1
			next_waystation_km += 250.0
			post_banner("PASSED THE WAYSTATION ----- ONE(1) MORE POMEGRANATE ADDED")
		
		if distance_km >= TARGET_DISTANCE_KM:
			is_sleeping = false
			autopilot_on = false
			trip_complete = true
			post_banner("1,000 KM COMPLETE, ARRIVEEEEEDDDDDD!", 15.0)

func set_phase(new_phase: Phase) -> void:
	if current_phase == new_phase:
		return
	current_phase = new_phase
	wind_intensity = 0.85 if current_phase == Phase.HIGH_ALERT else 0.2
	alert_state_changed.emit(current_phase == Phase.HIGH_ALERT)

func shift_gear(delta_gear: int) -> void:
	var next_gear := clampi(current_gear + delta_gear, 1, 4)
	if next_gear != current_gear:
		current_gear = next_gear
		gear_changed.emit(current_gear)
		

func set_gear(new_gear: int) -> void:
	var clamped := clampi(new_gear, 1, 4)
	if clamped != current_gear:
		current_gear = clamped
		gear_changed.emit(current_gear)

func post_banner(msg: String, duration: float = 4.0) -> void:
	status_banner = msg
	status_banner_timer = duration

func crack_pomegranate() -> void:
	if arils_left > 0:
		post_banner("FINISH CURRENT SEEDS FIRST [E]")
		return
	if pomegranates_whole <= 0:
		post_banner("NO POMEGRANATES LEFT UNTIL NEXT WAYSTATION")
		return
	pomegranates_whole -= 1
	arils_left = 5
	post_banner("POMEGRANATE CRACKED WITH 5 SEEDS READY [E]")

func eat_aril() -> void:
	if arils_left <= 0:
		if pomegranates_whole > 0:
			crack_pomegranate()
		else:
			post_banner("NO SEEDS REMAIING")
		return
	arils_left -= 1
	focus = minf(100.0, focus + 38.0)
	post_banner("ATE POMEGRANATE SEED -> RESTORED YOUR FOCUS.... THEYRE BETTER WHEN THEYRE COLD BTW")

func apply_navigation_fix(chart_index: int) -> void:
	course_bearing = 100.0
	if chart_index == 0:
		distance_km = minf(TARGET_DISTANCE_KM, distance_km + 35.0)
		post_banner("YOUVE GOTTEN BACK YOUR BEARINGS TOWARDS THE ISLES AND FOUND YOURSELF A 35KM SHORTCUT")
	else:
		fog_clear_timer = 20.0
		focus = minf(100.0, focus + 20.0)
		post_banner("YOUVE GOTTEN BACK YOUR BEARINGS TOWARDS THE QUEEN'S CROWN, THE FOGS ALSO THINNED")

func get_recommended_gear() -> int:
	if road_grade_degrees > 2.5 or road_grade_degrees < -2.5:
		return 2
	if overheated:
		return 2
	return 3 if engine_heat > 75.0 else 4

func is_gear_strained(gear: int) -> bool:
	if road_grade_degrees > 2.5 and gear >= 3:
		return true
	if road_grade_degrees < -2.5 and gear >= 4:
		return true
	if gear == 4 and engine_heat > 80.0:
		return true
	return false

func get_clock_string() -> String:
	var elapsed_min: int = roundi(NIGHT_DURATION_SECONDS - night_seconds_left)
	var total_min: int = (21 * 60) + elapsed_min
	var hh: int = (total_min / 60) % 24
	var mm: int = total_min % 60
	return "%02d:%02d" % [hh, mm]

func restart_trip() -> void:
	distance_km = 0.0
	night_seconds_left = NIGHT_DURATION_SECONDS
	current_gear = 3
	current_speed = 28.0
	target_speed = 28.0
	road_grade_degrees = 0.0
	target_grade_degrees = 0.0
	time_of_night = 0.0
	engine_heat = 15.0
	last_heat_rate = 0.0
	overheated = false
	autopilot_on = false
	is_sleeping = false
	dream_blend = 0.0
	engine_strain = 0.0
	vent_open = false
	brake_held = false
	course_bearing = 100.0
	focus = 100.0
	fog_clear_timer = 0.0
	pomegranates_whole = 2
	arils_left = 0
	next_waystation_km = 250.0
	upcoming_forecast = ""
	status_banner = ""
	status_banner_timer = 0.0
	trip_complete = false
	trip_failed = false
	set_phase(Phase.CALM_CRUISE)
	fog_density = 0.55
	target_fog_density = 0.55
	trip_restarted.emit()

func toggle_autopilot() -> void:
	if trip_complete or trip_failed:
		return
	autopilot_on = not autopilot_on
	if not autopilot_on and is_sleeping:
		is_sleeping = false
		post_banner("autopilot off -> woke up")
	else:
		post_banner("autopilot on" if autopilot_on else "clanker is off")

func toggle_sleep() -> void:
	if trip_complete or trip_failed:
		return
	if is_sleeping:
		is_sleeping = false
		post_banner("woke up")
		return
	if not autopilot_on:
		post_banner("turn on autopilot [a] first")
		return
	is_sleeping = true
	post_banner("zzzz... napping on autopilot")

func grant_dream_seed() -> void:
	if arils_left < 5:
		arils_left += 1
		post_banner("dream bonbus -> +1 seed, hedgehog queen is very happy")
	else:
		focus = minf(100.0, focus + 12.0)
		post_banner("good dream -> resting faster")

func get_horizon_color() -> Color:
	var dawn: float = smoothstep(0.70, 1.0, time_of_night)
	var col: Color = SKY_HORIZON_COLOR.lerp(Color(0.46, 0.54, 0.62), fog_density * 0.35)
	return col.lerp(Color(0.74, 0.52, 0.45), dawn * 0.8)
