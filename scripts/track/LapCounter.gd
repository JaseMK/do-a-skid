class_name LapCounter
extends Node2D

## Manages lap counting for one car.
## Place as parent of all Checkpoint nodes on the track.
## Checkpoints must be numbered 0, 1, 2 ... N-1 in order around the circuit.
## Checkpoint 0 is the start/finish line.
##
## Flow: car starts before the line. The first crossing of checkpoint 0
## begins lap 1 (emits lap_started). Subsequent crossings complete laps.

@export var total_laps: int = 6

signal lap_started(lap: int)          ## fires when a new lap begins
signal lap_completed(lap: int)        ## fires when a lap is finished
signal race_finished()                ## fires when final lap is completed
signal checkpoint_crossed(index: int) ## fires for any valid checkpoint

var current_lap: int = 1   ## lap currently being driven (1-indexed)

var _checkpoint_count: int = 0
var _next_expected: int = 0       ## start by waiting for the initial line crossing
var _intermediate_crossed: int = 0
var _pre_race: bool = true        ## true until the car first crosses the start line


func _ready() -> void:
	for child in get_children():
		if child.has_signal("car_passed"):
			_checkpoint_count += 1
			child.car_passed.connect(_on_checkpoint_passed)
	print("LapCounter ready — %d checkpoints found" % _checkpoint_count)
	# Don't emit lap_started here — wait for the car to cross checkpoint 0.


func _on_checkpoint_passed(index: int) -> void:
	# Reject out-of-order crossings (prevents shortcuts)
	if index != _next_expected:
		return

	checkpoint_crossed.emit(index)

	if _pre_race:
		# First crossing of the start line — begin lap 1
		_pre_race = false
		_next_expected = 1 % max(_checkpoint_count, 1)
		lap_started.emit(current_lap)
		return

	_next_expected = (index + 1) % _checkpoint_count

	if index == 0:
		# Finish line crossed during a lap
		if _intermediate_crossed >= _checkpoint_count - 1:
			# All intermediate checkpoints were hit — valid lap
			if current_lap >= total_laps:
				print("RACE FINISHED!")
				race_finished.emit()
			else:
				current_lap += 1
				print("LAP %d / %d" % [current_lap, total_laps])
				lap_completed.emit(current_lap - 1)
				lap_started.emit(current_lap)
		_intermediate_crossed = 0
	else:
		_intermediate_crossed += 1
