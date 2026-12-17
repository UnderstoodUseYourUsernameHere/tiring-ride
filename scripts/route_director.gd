extends Node

enum Kind { FLAT, CLIMB, DESCENT, FOG }

var segments: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var _seed_counter: int = 144509

func _ready() -> void:
	build_route(_seed_counter)

func reset() -> void:
	_seed_counter += 1
	build_route(_seed_counter)

func build_route(route_seed: int) -> void:
	rng.seed = route_seed
	segments.clear()
	
	## Scripted opener so theres always a climb and descend when starting
	segments.append({"start": 0.0, "end": 42.0, "kind": Kind.FLAT, "grade": 0.0, "fog": 0.54, "label": "FLAT BASIN"})
	segments.append({"start": 42.0, "end": 88.0, "kind": Kind.CLIMB, "grade": 8.5, "fog": 0.70, "label": "CLIMB +8.5° (Gear 2)"})
	segments.append({"start": 88.0, "end": 128.0, "kind": Kind.FLAT, "grade": 0.0, "fog": 0.56, "label": "PLATEU"})
	segments.append({"start": 128.0, "end": 170.0, "kind": Kind.DESCENT, "grade": -7.5, "fog": 0.64, "label": "DROP -7.5° (Gear 2)"})
	
	var cursor: float = 170.0
	var need_flat: bool = true
	var last_hazard: Kind = Kind.DESCENT
	
	while cursor < TransitState.TARGET_DISTANCE_KM:
		var seg_len: float = rng.randf_range(40.0, 72.0) if need_flat else rng.randf_range(42.0, 68.0)
		var end_km: float = minf(TransitState.TARGET_DISTANCE_KM, cursor + seg_len)
		if need_flat:
			segments.append({"start": cursor, "end": end_km, "kind": Kind.FLAT, "grade": 0.0, "fog": 0.56, "label": "FLAT BASIN"})
		else:
			var choices: Array[Kind] = [Kind.CLIMB, Kind.DESCENT, Kind.FOG]
			choices.erase(last_hazard)
			var pick: Kind = choices[rng.randi_range(0, choices.size() - 1)]
			last_hazard = pick
			match pick:
				Kind.CLIMB:
					segments.append({"start": cursor, "end": end_km, "kind": pick, "grade": 8.5, "fog": 0.72, "label": "CLIMB +8.5° (Gear 2)"})
				Kind.DESCENT:
					segments.append({"start": cursor, "end": end_km, "kind": pick, "grade": -7.5, "fog": 0.66, "label": "DROP -7.5° (Gear... 2)"})
				Kind.FOG:
					segments.append({"start": cursor, "end": end_km, "kind": pick, "grade": 1.5, "fog": 0.92, "label": "DENSE FOG"})
		need_flat = not need_flat
		cursor = end_km

func get_segment_at(km: float) -> Dictionary:
	for seg in segments:
		if km >= seg["start"] and km <= seg["end"]:
			return seg
	return segments[segments.size() - 1]

func _process(delta: float) -> void:
	if TransitState.trip_complete or TransitState.trip_failed:
		TransitState.upcoming_forecast = ""
		return
	
	var km: float = TransitState.distance_km
	var cur: Dictionary = get_segment_at(km)
	var is_hazard: bool = cur["kind"] != Kind.FLAT
	
	TransitState.set_phase(TransitState.Phase.HIGH_ALERT if is_hazard else TransitState.Phase.CALM_CRUISE)
	TransitState.target_grade_degrees = cur["grade"]
	TransitState.target_fog_density = cur["fog"]
	
	var ahead: Dictionary = get_segment_at(minf(TransitState.TARGET_DISTANCE_KM, km + 26.0))
	if ahead["start"] != cur["start"] and ahead["kind"] != Kind.FLAT:
		var dist_to: int = maxi(1, roundi(ahead["start"] - km))
		TransitState.upcoming_forecast = "IN %d Km: %s" % [dist_to, ahead["label"]]
	else:
		TransitState.upcoming_forecast = ""

func debug_jump_next_segment() -> void:
	var cur: Dictionary = get_segment_at(TransitState.distance_km)
	TransitState.distance_km = minf(TransitState.TARGET_DISTANCE_KM - 1.0, cur["end"] + 0.5)
	
