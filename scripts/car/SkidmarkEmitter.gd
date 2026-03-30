class_name SkidmarkEmitter
extends Node

## Monitors car sliding and emits skidmark segments to SkidmarkLayer.
## Attach to a car node. Set skidmark_layer reference from the parent scene.

## Lateral speed (px/s) above which marks begin — raised to filter casual cornering
const SLIDE_THRESHOLD := 60.0
## Braking speed (px/s backward deceleration) that also triggers marks
const BRAKE_THRESHOLD := 40.0
## Minimum distance between mark points (avoids over-sampling at low speed)
const MIN_POINT_DISTANCE := 6.0

var skidmark_layer: SkidmarkLayer = null

var _is_skidding: bool = false
var _last_mark_pos: Vector2 = Vector2.ZERO


func update(lateral_speed: float, forward_speed: float, brake_input: float, world_pos: Vector2) -> void:
	## Called each physics frame by CarPhysics.
	var sliding := absf(lateral_speed) > SLIDE_THRESHOLD
	var hard_braking := brake_input > 0.5 and absf(forward_speed) > BRAKE_THRESHOLD

	if not (sliding or hard_braking):
		_is_skidding = false
		_last_mark_pos = Vector2.ZERO
		return

	if skidmark_layer == null:
		return

	# Intensity: starts at 0 at the threshold, reaches 1.0 only at extreme slides.
	# No minimum clamp — subtle slides should produce near-invisible marks.
	var intensity := clampf((absf(lateral_speed) - SLIDE_THRESHOLD) / 220.0, 0.0, 1.0)

	if not _is_skidding:
		# Starting a new skid — seed the start position
		_last_mark_pos = world_pos
		_is_skidding = true
		return

	# Only emit a new segment once the car has moved far enough
	if world_pos.distance_to(_last_mark_pos) >= MIN_POINT_DISTANCE:
		skidmark_layer.add_segment(_last_mark_pos, world_pos, intensity)
		_last_mark_pos = world_pos
