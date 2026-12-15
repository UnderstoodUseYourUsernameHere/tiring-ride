extends Node2D

const W: float = 1280.0
const H: float = 720.0
const TOP_BEZEL: float = 34.0
const BOTTOM_SILL: float = 96.0
const SIDE_PILLAR: float = 42.0
const CORNER_RADIUS: float = 18.0

func _process(delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var frame_col := Color(0.04, 0.05, 0.07)
	var trim_col := Color(0.11, 0.14, 0.18)
	var etch_col := Color(0.55, 0.68, 0.78, 0.55)
	var alert_col := Color(0.88, 0.28, 0.32, 0.75)
	
	draw_rect(Rect2(0.0, 0.0, W, TOP_BEZEL), frame_col)
	draw_rect(Rect2(0.0, H - BOTTOM_SILL, W, BOTTOM_SILL), frame_col)
	draw_rect(Rect2(0.0, 0.0, SIDE_PILLAR, H), frame_col)
	draw_rect(Rect2(W - SIDE_PILLAR, 0.0, SIDE_PILLAR, H), frame_col)
	
	var inner_rect := Rect2(SIDE_PILLAR, TOP_BEZEL, W - SIDE_PILLAR * 2.0, H - TOP_BEZEL - BOTTOM_SILL)
	draw_rect(inner_rect, trim_col, false, 3.0)
	draw_line(Vector2(0.0, H - BOTTOM_SILL), Vector2(W, H - BOTTOM_SILL), Color(0.16, 0.20, 0.25), 2.0)
	
	for i in range(1, 20):
		var tx: float = lerpf(inner_rect.position.x + 40.0, inner_rect.end.x - 40.0, float(i) / 20.0)
		var tick_h: float = 10.0 if i % 5 == 0 else 5.0
		draw_line(Vector2(tx, inner_rect.position.y + 6.0), Vector2(tx, inner_rect.position.y + 6.0 + tick_h), etch_col, 1.0)
	
	var inc_center := Vector2(inner_rect.position.x + 36.0, inner_rect.get_center().y)
	draw_arc(inc_center, 22.0, -PI * 0.35, PI * 0.35, 16, etch_col, 1.5)
	var pitch_rad: float = deg_to_rad(TransitState.road_grade_degrees * 3.0)
	var needle_end := inc_center + Vector2(cos(pitch_rad), -sin(pitch_rad)) * 20.0
	var active_col := alert_col if TransitState.current_phase == TransitState.Phase.HIGH_ALERT else etch_col
	draw_line(inc_center, needle_end, active_col, 2.0)
	
	var font := ThemeDB.fallback_font
	var status_str := "PHASE: %s  |  DIST: %06.1f / 1000.0 KM  |  GEAR: %d (%d KM/H)  |  GRADE: %+.1f°" % [
		"ALERT - FOG_PASS" if TransitState.current_phase == TransitState.Phase.HIGH_ALERT else "LOW GEAR CRUISING",
		TransitState.distance_km,
		TransitState.current_gear,
		roundi(TransitState.current_speed * 3.6),
		TransitState.road_grade_degrees
	]
	draw_string(font, Vector2(inner_rect.position.x + 18.0, inner_rect.position.y + 32.0), status_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, active_col)
