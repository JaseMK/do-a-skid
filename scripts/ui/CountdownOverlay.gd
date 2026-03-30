class_name CountdownOverlay
extends CanvasLayer

## Displays 3 → 2 → 1 → GO! then hides itself and emits countdown_finished.

signal countdown_finished

var _label: Label


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 160)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_constant_override("outline_size", 8)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	root.add_child(_label)


func start() -> void:
	_show("3")
	await get_tree().create_timer(1.0).timeout
	_show("2")
	await get_tree().create_timer(1.0).timeout
	_show("1")
	await get_tree().create_timer(1.0).timeout
	_show("GO!")
	await get_tree().create_timer(0.7).timeout
	visible = false
	countdown_finished.emit()


func _show(text: String) -> void:
	_label.text = text
