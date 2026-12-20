extends Node2D

const VIEW_WIDTH: float = 1600.0
const VIEW_HEIGHT: float = 900.0
const ORIGIN_OFFSET := Vector2(-160.0, -90.0)

func _process(delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var dusk_factor: float = clampf(1.0 - (TransitState.time_of_night * 4.0), 0.0, 1.0)
	var fog: float = TransitState.fog_density
	var zenith_col: Color = TransitState.SKY_ZENITH_COLOR.lerp(Color(0.09, 0.12, 0.17), dusk_factor)
	var mid_col: Color = Color(0.16, 0.21, 0.28).lerp(TransitState.SKY_HORIZON_COLOR, fog * 0.42)
	var horizon_col: Color = TransitState.get_horizon_color()
	var dawn: float = smoothstep(0.70, 1.0, TransitState.time_of_night)
	mid_col = mid_col.lerp(Color(0.30, 0.27, 0.37), dawn * 0.6)
	zenith_col = zenith_col.lerp(Color(0.10, 0.13, 0.21), dawn * 0.5)
	
	var rect_top := Rect2(ORIGIN_OFFSET, Vector2(VIEW_WIDTH, VIEW_HEIGHT * 0.45))
	var rect_bottom := Rect2(ORIGIN_OFFSET + Vector2(0.0, VIEW_HEIGHT * 0.45), Vector2(VIEW_WIDTH, VIEW_HEIGHT * 0.55))
	
	_draw_vertical_gradient(rect_top, zenith_col, mid_col)
	_draw_vertical_gradient(rect_bottom, mid_col, horizon_col)

func _draw_vertical_gradient(rect: Rect2, top_color: Color, bottom_color: Color) -> void:
	var pts := PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y)
	])
	var cols := PackedColorArray([
		top_color,
		top_color,
		bottom_color,
		bottom_color
	])
	draw_polygon(pts, cols)
