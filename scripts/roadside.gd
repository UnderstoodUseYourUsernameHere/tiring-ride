extends Node2D

const ROAD_TOP: float = 561.0
const ROAD_BOTTOM: float = 890.0
const POST_SPACING: float = 235.0

var travel_px: float = 0.0

func _process(delta: float) -> void:
	travel_px += TransitState.current_speed * 20.0 * delta
	queue_redraw()

func  _draw() -> void:
	var fog_amount: float = TransitState.fog_density
	draw_rect(
		Rect2(-220.0, ROAD_TOP - 8.0, 1720.0, 30.0),
		Color(0.24, 0.30, 0.37, 0.38 + fog_amount * 0.14)
	)
	draw_rect(
		Rect2(-220.0, ROAD_TOP + 15.0, 1720.0, ROAD_BOTTOM - ROAD_TOP),
		Color(0.075, 0.09, 0.115)
	)
	draw_line(
		Vector2(-220.0, ROAD_TOP + 20.0),
		Vector2(1500.0, ROAD_TOP + 20.0),
		Color(0.44, 0.48, 0.52, 0.35),
		2.0
	)
	var streak_offset: float = fposmod(travel_px * 1.4, 180.0)
	
	for i in range(-2, 11):
		var x: float = float(i) * 180.0 - streak_offset
		draw_line(
			Vector2(x, ROAD_TOP + 46.0),
			Vector2(x + 76.0, ROAD_TOP + 46.0),
			Color(0.42, 0.46, 0.49, 0.34),
			2.0
		)
	
	var post_offset: float = fposmod(travel_px, POST_SPACING)
	
	for i in range(-2, 9):
		var x: float = float(i) * POST_SPACING - post_offset
		var post_top := Vector2(x, ROAD_TOP + 3.0)
	
		draw_line(
			post_top,
			Vector2(x, ROAD_TOP + 37.0),
			Color(0.075, 0.085, 0.105),
			5.0
		)
		draw_rect(
			Rect2(x - 3.0, post_top.y + 5.0, 6.0, 5.0),
			Color(0.70, 0.38, 0.30, 0.85)
		)
	draw_line(
		Vector2(-220.0, ROAD_TOP + 38.0),
		Vector2(1500.0, ROAD_TOP + 38.0),
		Color(0.15, 0.18, 0.21, 0.9),
		5.0
	)
	draw_line(
		Vector2(-220.0, ROAD_TOP + 35.0),
		Vector2(1500.0, ROAD_TOP + 35.0),
		Color(0.39, 0.44, 0.48, 0.43),
		1.0
	)
