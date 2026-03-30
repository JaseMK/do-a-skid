class_name RaceManager
extends Node

## Owns the top-level race state machine: COUNTDOWN → RACING → FINISHED.
## Controls car locking, race timer, and restart input.

enum State { COUNTDOWN, RACING, FINISHED }

var state: State = State.COUNTDOWN

var _cars: Array[CarPhysics] = []
var _results_screen: ResultsScreen
var _hud: HUD

var _race_time: float = 0.0


func setup(cars: Array[CarPhysics], lap_counter: Node, hud: HUD, results_screen: ResultsScreen) -> void:
	_cars = cars
	_hud = hud
	_results_screen = results_screen
	lap_counter.race_finished.connect(_on_race_finished)


func begin_countdown(overlay: CountdownOverlay) -> void:
	_set_all_locked(true)
	overlay.countdown_finished.connect(_on_countdown_finished)
	overlay.start()


func _process(delta: float) -> void:
	if state == State.RACING:
		_race_time += delta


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
	_results_screen.show_results(_race_time, _hud.best_lap)


func _set_all_locked(locked: bool) -> void:
	for car in _cars:
		car.locked = locked
