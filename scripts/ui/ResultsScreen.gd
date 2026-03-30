class_name ResultsScreen
extends CanvasLayer

## Shown when the race ends. Displays total time and best lap.
## Purely a display component — RaceManager handles the restart input.

var _total_label: Label
var _best_label: Label


func _ready() -> void:
	visible = false

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.0, 0.0, 0.0, 0.72)
	add_child(bg)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	_make_label(root, "RACE FINISHED", 54, Color(1.0, 0.9, 0.1), -130)
	_total_label  = _make_label(root, "",              36, Color.WHITE,             -40)
	_best_label   = _make_label(root, "",              30, Color(0.6, 1.0, 0.6),    20)
	_make_label(root, "ENTER / SPACE  to restart",     22, Color(0.6, 0.6, 0.6),    110)


func show_results(total_time: float, best_lap: float) -> void:
	visible = true
	_total_label.text = "TOTAL TIME   " + _format_time(total_time)
	_best_label.text  = "BEST LAP     " + (_format_time(best_lap) if best_lap < INF else "--:--.--")


func _make_label(parent: Control, text: String, font_size: int, color: Color, y_offset: float) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.custom_minimum_size = Vector2(900, 0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	# Anchor to centre of screen, offset vertically
	lbl.anchor_left   = 0.5
	lbl.anchor_right  = 0.5
	lbl.anchor_top    = 0.5
	lbl.anchor_bottom = 0.5
	lbl.offset_left   = -450
	lbl.offset_right  = 450
	lbl.offset_top    = y_offset
	lbl.offset_bottom = y_offset + font_size + 8
	parent.add_child(lbl)
	return lbl


func _format_time(t: float) -> String:
	var mins   := int(t / 60.0)
	var secs   := int(fmod(t, 60.0))
	var centis := int(fmod(t, 1.0) * 100)
	return "%d:%02d.%02d" % [mins, secs, centis]
