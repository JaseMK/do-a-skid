class_name LapCounter
extends Node2D

## Manages lap counting and timing for one car.
## Scene-placed instance (player): sits as parent of Checkpoint nodes; _ready() auto-connects.
## Programmatic instances (AI): call connect_to_checkpoint_node() after add_child().
## Set tracked_car so the counter only responds to one specific car body.

@export var total_laps: int = 6

signal lap_started(lap: int)
signal lap_completed(lap: int)
signal race_finished()
signal checkpoint_crossed(index: int)

var current_lap: int = 1
var tracked_car: Node = null   ## if set, ignore crossings by any other car
var best_lap_time: float = INF ## best completed lap time in seconds
var finished: bool = false     ## true once race_finished has been emitted

var _checkpoint_count: int = 0
var _next_expected: int = 0
var _intermediate_crossed: int = 0
var _pre_race: bool = true
var _lap_timer: float = 0.0
var _timing: bool = false


func _ready() -> void:
	_connect_checkpoints(get_children())


func connect_to_checkpoint_node(parent: Node) -> void:
	## Call this for programmatically created LapCounters (AI cars).
	_connect_checkpoints(parent.get_children())


func get_race_progress() -> float:
	## Comparable progress score: higher = further through the race.
	if _pre_race:
		return 0.0
	if finished:
		return float(total_laps * _checkpoint_count)
	return float((current_lap - 1) * _checkpoint_count + _intermediate_crossed)


func _process(delta: float) -> void:
	if _timing:
		_lap_timer += delta


func _connect_checkpoints(nodes: Array) -> void:
	for node in nodes:
		if node.has_signal("car_passed"):
			_checkpoint_count += 1
			node.car_passed.connect(_on_checkpoint_passed)


func _on_checkpoint_passed(index: int, car: Node) -> void:
	if tracked_car != null and car != tracked_car:
		return
	if index != _next_expected:
		return

	checkpoint_crossed.emit(index)

	if _pre_race:
		_pre_race = false
		_next_expected = 1 % max(_checkpoint_count, 1)
		_lap_timer = 0.0
		_timing = true
		lap_started.emit(current_lap)
		return

	_next_expected = (index + 1) % _checkpoint_count

	if index == 0:
		if _intermediate_crossed >= _checkpoint_count - 1:
			# Record lap time
			if _lap_timer < best_lap_time:
				best_lap_time = _lap_timer
			_lap_timer = 0.0
			if current_lap >= total_laps:
				finished = true
				_timing = false
				race_finished.emit()
			else:
				current_lap += 1
				lap_completed.emit(current_lap - 1)
				lap_started.emit(current_lap)
		_intermediate_crossed = 0
	else:
		_intermediate_crossed += 1
