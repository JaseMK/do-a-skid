class_name SkidmarkLayer
extends Node2D

## Draws all skidmarks for the race directly onto this canvas item.
## Marks accumulate and never fade. Call clear() at race start.
##
## Architecture note: this node sits at world-space origin (position 0,0)
## so skidmark coordinates can be passed in world space directly.

# Each entry: { from: Vector2, to: Vector2, width: float, color: Color }
var _segments: Array = []

# Skidmark appearance.
# Alpha is intentionally low — marks get dark through repeated passes,
# not from a single skid. Godot's draw_line alpha-composites each call,
# so overlapping segments on the same spot stack naturally.
const BASE_ALPHA := 0.11   # per segment opacity — very subtle individually
const SKID_WIDTH := 22.0


func add_segment(from: Vector2, to: Vector2, intensity: float = 1.0) -> void:
	## intensity 0.0–1.0: scales alpha from near-invisible to BASE_ALPHA.
	## Only extreme slides hit intensity 1.0; moderate slides sit around 0.3–0.5.
	var col := Color(0.08, 0.08, 0.08, BASE_ALPHA * intensity)
	_segments.append({ "f": from, "t": to, "w": SKID_WIDTH, "c": col })
	queue_redraw()


func clear() -> void:
	_segments.clear()
	queue_redraw()


func _draw() -> void:
	for seg in _segments:
		draw_line(seg["f"], seg["t"], seg["c"], seg["w"], true)
