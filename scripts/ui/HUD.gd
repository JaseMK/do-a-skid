class_name HUD
extends CanvasLayer

## On-screen display: lap counter, lap timer, best lap time, race position.

var _lap_label: Label
var _time_label: Label
var _best_label: Label
var _position_label: Label

var _lap_time: float = 0.0
var best_lap: float = INF
var _timing: bool = false
var _race_done: bool = false
var _total_laps: int = 3
var _current_lap: int = 1


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	_lap_label = _make_label(root, "LAP 1 / 3", Vector2(20, 16), 26)
	_lap_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.1))

	_time_label = _make_label(root, "0:00.00", Vector2(20, 52), 22)

	_best_label = _make_label(root, "BEST  --:--.--", Vector2(20, 82), 18)
	_best_label.add_theme_color_override("font_color", Color(0.65, 0.65, 0.65))

	# Position indicator — top-right corner
	_position_label = Label.new()
	_position_label.text = ""
	_position_label.anchor_left   = 1.0
	_position_label.anchor_right  = 1.0
	_position_label.anchor_top    = 0.0
	_position_label.anchor_bottom = 0.0
	_position_label.offset_left   = -220
	_position_label.offset_right  = -20
	_position_label.offset_top    = 16
	_position_label.offset_bottom = 60
	_position_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_position_label.add_theme_font_size_override("font_size", 26)
	_position_label.add_theme_color_override("font_color", Color.WHITE)
	_position_label.add_theme_constant_override("outline_size", 2)
	_position_label.add_theme_color_override("font_outline_color", Color.BLACK)
	root.add_child(_position_label)


func _make_label(parent: Control, text: String, pos: Vector2, font_size: int) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_constant_override("outline_size", 2)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	parent.add_child(lbl)
	return lbl


func connect_to_lap_counter(lc: Node) -> void:
	_total_laps = lc.total_laps
	_current_lap = lc.current_lap
	lc.lap_started.connect(_on_lap_started)
	lc.lap_completed.connect(_on_lap_completed)
	lc.race_finished.connect(_on_race_finished)
	_update_lap_label()


func update_position(pos: int, total: int) -> void:
	_position_label.text = "P%d / %d" % [pos, total]


func _process(delta: float) -> void:
	if _timing and not _race_done:
		_lap_time += delta
		_time_label.text = _format_time(_lap_time)


func _on_lap_started(lap: int) -> void:
	_current_lap = lap
	_lap_time = 0.0
	_timing = true
	_update_lap_label()


func _on_lap_completed(_lap: int) -> void:
	if _lap_time < best_lap:
		best_lap = _lap_time
		_best_label.text = "BEST  " + _format_time(best_lap)


func _on_race_finished() -> void:
	if _lap_time < best_lap:
		best_lap = _lap_time
		_best_label.text = "BEST  " + _format_time(best_lap)
	_timing = false
	_lap_label.text = "FINISHED!"
	_race_done = true


func _update_lap_label() -> void:
	_lap_label.text = "LAP %d / %d" % [_current_lap, _total_laps]


func _format_time(t: float) -> String:
	var mins   := int(t / 60.0)
	var secs   := int(fmod(t, 60.0))
	var centis := int(fmod(t, 1.0) * 100)
	return "%d:%02d.%02d" % [mins, secs, centis]
