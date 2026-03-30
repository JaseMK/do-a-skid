class_name RaceManager
extends Node

## Owns the race state machine: COUNTDOWN → RACING → FINISHED.
## Tracks all cars' lap progress, updates HUD position, and builds the results table.

enum State { COUNTDOWN, RACING, FINISHED }

var state: State = State.COUNTDOWN

var _cars: Array[CarPhysics] = []
var _all_lap_counters: Array    ## [player_lc, ai_lc, ai_lc, ...]
var _car_labels: Array[String]  ## ["You", "CPU 1", ...]
var _player_lc: Node
var _results_screen: ResultsScreen
var _hud: HUD

var _race_time: float = 0.0
var _last_position: int = 0


func setup(cars: Array[CarPhysics], all_lap_counters: Array, car_labels: Array[String],
		hud: HUD, results_screen: ResultsScreen) -> void:
	_cars = cars
	_all_lap_counters = all_lap_counters
	_car_labels = car_labels
	_player_lc = all_lap_counters[0]
	_hud = hud
	_results_screen = results_screen
	_player_lc.race_finished.connect(_on_race_finished)


func begin_countdown(overlay: CountdownOverlay) -> void:
	_set_all_locked(true)
	overlay.countdown_finished.connect(_on_countdown_finished)
	overlay.start()


func _process(delta: float) -> void:
	if state != State.RACING:
		return
	_race_time += delta
	_update_position()


func _unhandled_input(event: InputEvent) -> void:
	if state != State.FINISHED:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			get_tree().reload_current_scene()


func _on_countdown_finished() -> void:
	state = State.RACING
	_set_all_locked(false)


func _on_race_finished() -> void:
	state = State.FINISHED
	_set_all_locked(true)
	_results_screen.show_results(_race_time, _build_results())


func _update_position() -> void:
	var player_progress: float = _player_lc.get_race_progress()
	var pos := 1
	for i in range(1, _all_lap_counters.size()):
		if _all_lap_counters[i].get_race_progress() > player_progress:
			pos += 1
	if pos != _last_position:
		_last_position = pos
		_hud.update_position(pos, _all_lap_counters.size())


func _build_results() -> Array:
	var entries := []
	for i in _all_lap_counters.size():
		var lc: LapCounter = _all_lap_counters[i]
		entries.append({
			"label":    _car_labels[i],
			"laps_done": lc.total_laps if i == 0 else lc.current_lap - 1,
			"best_lap": lc.best_lap_time,
			"progress": lc.get_race_progress(),
		})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["progress"] > b["progress"])
	return entries


func _set_all_locked(locked: bool) -> void:
	for car in _cars:
		car.locked = locked
