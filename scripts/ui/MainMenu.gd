extends Control

const GameScene := preload("res://scenes/game/Game.tscn")

var _prompt_label: Label
var _blink_timer: float = 0.0
var _prompt_visible: bool = true


func _ready() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.06, 0.04)
	add_child(bg)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	_make_label(root, "DO A SKID",         100, Color(1.0, 0.9, 0.1), -200)
	_make_label(root, "RETRO RACING",       28, Color(0.45, 0.75, 0.45), -60)
	_prompt_label = _make_label(root, "PRESS  ENTER  TO  RACE", 36, Color.WHITE, 100)


func _process(delta: float) -> void:
	_blink_timer += delta
	if _blink_timer >= 0.55:
		_blink_timer = 0.0
		_prompt_visible = not _prompt_visible
		_prompt_label.modulate.a = 1.0 if _prompt_visible else 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			get_tree().change_scene_to_packed(GameScene)


func _make_label(parent: Control, text: String, font_size: int,
		color: Color, y_offset: float) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.custom_minimum_size = Vector2(1000, 0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.anchor_left   = 0.5
	lbl.anchor_right  = 0.5
	lbl.anchor_top    = 0.5
	lbl.anchor_bottom = 0.5
	lbl.offset_left   = -500
	lbl.offset_right  = 500
	lbl.offset_top    = y_offset
	lbl.offset_bottom = y_offset + font_size + 10
	parent.add_child(lbl)
	return lbl
