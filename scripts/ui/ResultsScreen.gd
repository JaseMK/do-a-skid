class_name ResultsScreen
extends CanvasLayer

## Race results overlay. Call show_results() when the race ends.

var _content_label: Label


func _ready() -> void:
	visible = false

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.0, 0.0, 0.0, 0.78)
	add_child(bg)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	_content_label = Label.new()
	_content_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content_label.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	_content_label.add_theme_font_size_override("font_size", 28)
	_content_label.add_theme_color_override("font_color", Color.WHITE)
	_content_label.add_theme_constant_override("outline_size", 3)
	_content_label.add_theme_color_override("font_outline_color", Color.BLACK)
	root.add_child(_content_label)


func show_results(total_time: float, results: Array) -> void:
	## results: Array of dicts sorted by finishing position.
	## Each dict: { label, laps_done, best_lap (float, INF if none) }
	visible = true

	var text := "RACE FINISHED\n"
	text += "Total time:  %s\n\n" % _format_time(total_time)

	for i in results.size():
		var r: Dictionary = results[i]
		var best_str := _format_time(r["best_lap"]) if r["best_lap"] < INF else "--:--.--"
		var status := "Finished" if i == 0 else "Lap %d" % r["laps_done"]
		text += "P%d  %-8s  %-10s  Best %s\n" % [i + 1, r["label"], status, best_str]

	text += "\nENTER / SPACE  to restart"
	_content_label.text = text


func _format_time(t: float) -> String:
	var mins   := int(t / 60.0)
	var secs   := int(fmod(t, 60.0))
	var centis := int(fmod(t, 1.0) * 100)
	return "%d:%02d.%02d" % [mins, secs, centis]
