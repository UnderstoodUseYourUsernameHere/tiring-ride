extends Node2D

@onready var route_director: Node = $"../RouteDirector"

const PANEL_POS := Vector2(880.0, 70.0)
const PANEL_W: float = 330.0
const ROW_H: float = 24.0

var _rows: Array = []

func _ready() -> void:
	_rows = [
		["skip to the next road segment", func(): route_director.debug_jump_next_segment()],
		["clock to 4:00", func(): TransitState.night_seconds_left = 60.0],
		["clock to 4:59 (lose screen)", func(): TransitState.night_seconds_left = 3.0],
		["freeze / unfreeze clock", func(): TransitState.debug_freeze_clock = not TransitState.debug_freeze_clock],
		["engine heat to 95", func(): TransitState.engine_heat = 95.0],
		["awake to 10", func(): TransitState.focus = 10.0],
		["bearing to 40", func(): TransitState.course_bearing = 40.0],
		["+1 pomegranate", func(): TransitState.pomegranates_whole += 1],
		["jump to 990km (win screen)", func(): TransitState.distance_km = 990.0]
	]

func _row_rect(i: int) -> Rect2:
	return Rect2(PANEL_POS.x, PANEL_POS.y + 30.0 + float(i) * ROW_H, PANEL_W, ROW_H)

func _process(delta: float) -> void:
	if TransitState.debug_open:
		queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		TransitState.debug_open = not TransitState.debug_open
		get_viewport().set_input_as_handled()
		queue_redraw()
		return
	if not TransitState.debug_open:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in range(_rows.size()):
			if _row_rect(i).has_point(event.position):
				_rows[i][1].call()
				get_viewport().set_input_as_handled()
				return

func _draw() -> void:
	var font := TransitState.UI_FONT
	if not TransitState.debug_open:
		draw_string(font, Vector2(52.0, 22.0), "f3 debug", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.50, 0.58, 0.66, 0.45))
		return
	
	var panel := Rect2(PANEL_POS, Vector2(PANEL_W, 38.0 + float(_rows.size()) * ROW_H))
	draw_rect(panel, Color(0.03, 0.04, 0.06, 0.92))
	draw_rect(panel, Color(0.30, 0.38, 0.46), false, 1.0)
	
	var title := "debug  /  f3 to close"
	if TransitState.debug_freeze_clock:
		title += "  /  clock frozen"
	draw_string(font, PANEL_POS + Vector2(12.0, 20.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.90, 0.72, 0.56))
	
	var mouse: Vector2 = get_local_mouse_position()
	for i in range(_rows.size()):
		var r := _row_rect(i)
		if r.has_point(mouse):
			draw_rect(r, Color(1.0, 1.0, 1.0, 0.07))
		draw_string(font, r.position + Vector2(12.0, 16.0), str(_rows[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.74, 0.82, 0.88))
