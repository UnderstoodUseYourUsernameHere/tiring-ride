extends Node2D

@onready var route_director: Node = $"../RouteDirector"

const W: float = 1280.0
const H: float = 720.0
const TOP_BEZEL: float = 34.0
const BOTTOM_SILL: float = 96.0
const SIDE_PILLAR: float = 42.0
const RIBBON_RECT := Rect2(450.0, 45.0, 380.0, 20.0)
const LOOKAHEAD_KM: float = 180.0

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
	
	var font := TransitState.UI_FONT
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
	
	var time_urgent: bool = TransitState.night_seconds_left < 90.0
	var clock_str := "%s  /  dawn 05:00" % TransitState.get_clock_string()
	draw_string(font, Vector2(inner_rect.end.x - 190.0, inner_rect.position.y + 28.0), clock_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, warn_col if time_urgent else etch_col)
	
	_draw_route_ribbon(font, bearing_low)
	
	if TransitState.trip_complete or TransitState.trip_failed:
		draw_rect(inner_rect, Color(0.03, 0.04, 0.06, 0.78))
		var title: String = "sanctuary reached" if TransitState.trip_complete else "05:00 - phili- dawn caught you"
		var sub: String = "1,000 km finished at %s" % TransitState.get_clock_string() if TransitState.trip_complete else "made it %d / 1,000km" % roundi(TransitState.distance_km)
		draw_string(font, Vector2(W * 0.5 - 130.0, H * 0.44), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.90, 0.82, 0.68))
		draw_string(font, Vector2(W * 0.5 - 130.0, H * 0.44 + 30.0), sub, HORIZONTAL_ALIGNMENT_LEFT,-1, 14, etch_col)
		draw_string(font, Vector2(W * 0.5 - 130.0, H * 0.44 + 62.0), "press enter to restart", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, warn_col if TransitState.trip_failed else Color(0.84, 0.90, 0.94))
		

func _draw_route_ribbon(font: Font, bearing_low: bool) -> void:
	var r := RIBBON_RECT
	draw_rect(r, Color(0.04, 0.05, 0.08, 0.45))
	draw_line(Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y), Color(0.28, 0.35, 0.42, 0.45), 1.0)
	
	var km: float = TransitState.distance_km
	var visible_until: float = km + (25.0 if bearing_low else LOOKAHEAD_KM)
	
	for seg in route_director.segments:
		var s0: float = maxf(km, seg["start"])
		var s1: float = minf(visible_until, seg["end"])
		if s1 <= s0:
			continue
		var x0: float = r.position.x + ((s0 - km) / LOOKAHEAD_KM) * r.size.x
		var x1: float = r.position.x + ((s1 - km) / LOOKAHEAD_KM) * r.size.x
		var base_y: float = r.end.y - 3.0
		var kind: int = seg["kind"]
		
		if kind == route_director.Kind.CLIMB:
			draw_colored_polygon(PackedVector2Array([Vector2(x0, r.end.y), Vector2(x0, base_y), Vector2(x1, r.position.y + 4.0), Vector2(x1, r.end.y)]), Color(0.76, 0.34, 0.30, 0.48))
		elif kind == route_director.Kind.DESCENT:
			draw_colored_polygon(PackedVector2Array([Vector2(x0, r.end.y), Vector2(x0, r.position.y + 4.0), Vector2(x1, base_y), Vector2(x1, r.end.y)]), Color(0.38, 0.56, 0.70, 0.46))
		elif kind == route_director.Kind.FOG:
			draw_rect(Rect2(x0, r.position.y + 3.0, x1 - x0, r.size.y - 4.0), Color(0.54, 0.62, 0.70, 0.24))
		else:
			draw_line(Vector2(x0, base_y), Vector2(x1, base_y), Color(0.42, 0.50, 0.58, 0.50), 1.5)
	
	for ws in [250.0, 500.0, 750.0, 1000.0]:
		if ws >= km and ws <= km + LOOKAHEAD_KM:
			var wx: float = r.position.x + ((ws - km) / LOOKAHEAD_KM) * r.size.x
			var col := Color(0.88, 0.78, 0.56, 0.85) if ws == 1000.0 else Color(0.76, 0.28, 0.34, 0.75)
			draw_line(Vector2(wx, r.position.y), Vector2(wx, r.end.y + 2.0), col, 1.5)
	
	if bearing_low:
		var bx: float = r.position.x + (25.0 / LOOKAHEAD_KM) * r.size.x
		draw_rect(Rect2(bx, r.position.y, r.end.x - bx, r.size.y), Color(0.06, 0.08, 0.11, 0.78))
		draw_string(font, Vector2(bx + 14.0, r.position.y + 14.0), "bearing lost -> gotta stargaze", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.84, 0.40, 0.38, 0.85))
	draw_line(Vector2(r.position.x, r.position.y - 2.0), Vector2(r.position.x, r.end.y + 2.0), Color(0.82, 0.88, 0.92, 0.85), 2.0)
