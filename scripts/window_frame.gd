extends Node2D

const W: float = 1280.0
const H: float = 720.0
const TOP_BEZEL: float = 34.0
const BOTTOM_SILL: float = 96.0
const SIDE_PILLAR: float = 42.0

func _process(delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var frame_col := Color(0.04, 0.05, 0.07)
	var trim_col := Color(0.11, 0.14, 0.18)
	var etch_col := Color(0.62, 0.72, 0.80, 0.62)
	var warn_col := Color(0.88, 0.36, 0.36, 0.89)
	
	draw_rect(Rect2(0.0, 0.0, W, TOP_BEZEL), frame_col)
	draw_rect(Rect2(0.0, H - BOTTOM_SILL, W, BOTTOM_SILL), frame_col)
	draw_rect(Rect2(0.0, 0.0, SIDE_PILLAR, H), frame_col)
	draw_rect(Rect2(W - SIDE_PILLAR, 0.0, SIDE_PILLAR, H), frame_col)
	
	var inner_rect := Rect2(SIDE_PILLAR, TOP_BEZEL, W - SIDE_PILLAR * 2.0, H - TOP_BEZEL - BOTTOM_SILL)
	draw_rect(inner_rect, trim_col, false, 2.0)
	draw_line(Vector2(0.0, H - BOTTOM_SILL), Vector2(W, H - BOTTOM_SILL), Color(0.16, 0.20, 0.25), 2.0)
	
	var font := ThemeDB.fallback_font
	var inc_center := Vector2(inner_rect.position.x + 34.0, inner_rect.get_center().y) ## inclinometer thing
	draw_arc(inc_center, 22.0, -PI * 0.38, PI * 0.38, 16, etch_col, 1.5)
	draw_line(inc_center + Vector2(16.0, 0.0), inc_center + Vector2(23.0, 0.0), etch_col, 1.0)
	var pitch_rad: float = deg_to_rad(TransitState.road_grade_degrees  * 4.2)
	var needle_col := warn_col if absf(TransitState.road_grade_degrees) > 4.0 else etch_col
	draw_line(inc_center, inc_center + Vector2(cos(pitch_rad), -sin(pitch_rad)) * 20.0, needle_col, 2.0)
	draw_string(font, inc_center + Vector2(-16.0, 36.0), "%+.1f°" % TransitState.road_grade_degrees, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, needle_col)
	
	var bearing_low: bool = TransitState.course_bearing < 60.0
	var nav_str := "%04d / 1000 km    *    bearing: %d%%" % [
		roundi(TransitState.distance_km),
		roundi(TransitState.course_bearing)
	]
	draw_string(font, Vector2(inner_rect.position.x + 20.0, inner_rect.position.y + 28.0), nav_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, warn_col if bearing_low else etch_col)
	
	if TransitState.upcoming_forecast != "":
		var forecast_msg: String = TransitState.upcoming_forecast if not bearing_low else "Youve drifted off your bearing, maybe stargazing will help?"
		draw_string(font, Vector2(inner_rect.position.x + 20.0, inner_rect.position.y + 50.0), forecast_msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.92, 0.68, 0.52, 0.90))
	
	if TransitState.status_banner_timer > 0.0:
		var alpha: float = clampf(TransitState.status_banner_timer, 0.0, 1.0)
		draw_string(font, Vector2(inner_rect.position.x + 20.0, inner_rect.position.y + 72.0), TransitState.status_banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.95, 0.80, 0.66, alpha))
