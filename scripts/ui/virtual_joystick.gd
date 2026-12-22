class_name TouchPad
extends Control

signal moved(dir: Vector2)

var output: Vector2 = Vector2.ZERO
var base_radius: float = 44.0
var knob_radius: float = 19.0
var touch_index: int = -1
var _knob_pos: Vector2 = Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_apply_settings()

func _apply_settings() -> void:
	var sc: float = float(GameState.settings.get("joystick_scale", 1.0))
	var al: float = float(GameState.settings.get("joystick_opacity", 0.75))
	base_radius = 44.0 * sc
	knob_radius = 19.0 * sc
	modulate = Color(1, 1, 1, clampf(al, 0.25, 1.0))
	custom_minimum_size = Vector2(base_radius * 2.5, base_radius * 2.5)
	size = custom_minimum_size
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	var center: Vector2 = size * 0.5
	if event is InputEventScreenTouch:
		var ev := event as InputEventScreenTouch
		if ev.pressed and touch_index == -1:
			touch_index = ev.index
			_update_knob(ev.position - center)
		elif not ev.pressed and ev.index == touch_index:
			touch_index = -1
			_reset_knob()
	elif event is InputEventScreenDrag:
		var ev := event as InputEventScreenDrag
		if ev.index == touch_index:
			_update_knob(ev.position - center)
	elif event is InputEventMouseButton:
		var ev := event as InputEventMouseButton
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed and touch_index == -1:
				touch_index = 99
				_update_knob(ev.position - center)
			elif not ev.pressed and touch_index == 99:
				touch_index = -1
				_reset_knob()
	elif event is InputEventMouseMotion and touch_index == 99:
		var ev := event as InputEventMouseMotion
		_update_knob(ev.position - center)

func _update_knob(delta: Vector2) -> void:
	var d: float = delta.length()
	if d > base_radius:
		delta = delta.normalized() * base_radius
	_knob_pos = delta
	output = delta / maxf(base_radius, 1.0)
	if output.length() < 0.12:
		output = Vector2.ZERO
	moved.emit(output)
	queue_redraw()

func _reset_knob() -> void:
	_knob_pos = Vector2.ZERO
	output = Vector2.ZERO
	moved.emit(output)
	queue_redraw()

func _draw() -> void:
	var c: Vector2 = size * 0.5
	draw_circle(c, base_radius, Color(0.08, 0.11, 0.15, 0.55))
	draw_arc(c, base_radius, 0.0, TAU, 28, Color(0.55, 0.85, 0.92, 0.48), 2.0)
	draw_circle(c + _knob_pos, knob_radius, Color(0.32, 0.72, 0.78, 0.72))
	draw_arc(c + _knob_pos, knob_radius, 0.0, TAU, 20, Color(0.85, 0.98, 1.0, 0.85), 1.8)
