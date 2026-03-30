class_name PlayerInput
extends Node

## Reads keyboard/gamepad input and exposes it as normalised floats.
## Swap this node for AIDriver to get the same interface from an AI.

func get_throttle() -> float:
	return Input.get_action_strength("accelerate")

func get_brake() -> float:
	return Input.get_action_strength("brake")

func get_steer() -> float:
	# -1.0 = full left, +1.0 = full right
	return Input.get_axis("steer_left", "steer_right")
