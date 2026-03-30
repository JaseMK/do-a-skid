class_name AIInput
extends Node

## AI driver. Drop in as a child of CarPhysics in place of PlayerInput.
## Call set_waypoints() with an array of world-space positions after adding to the scene tree.
## Set rubber_band_target to the player car node to enable rubber banding.

## Steering gain — higher = more aggressive corrections, but can cause weaving.
@export var steer_gain: float = 2.8

## How many waypoints ahead to scan for upcoming corners.
## Higher values = braking begins earlier. 3–5 is a good range.
@export var lookahead_count: int = 4

## Rubber band — how strongly the AI car chases the leader when left behind.
## 0.0 = no effect. 0.15 = subtle. 0.4 = very aggressive catch-up.
@export var rubber_band_strength: float = 0.15
## Distance (px) the AI must be behind the target before rubber banding activates.
@export var rubber_band_distance: float = 700.0

## Random steering wander — keeps AI lines slightly different each race.
## 0.0 = deterministic. 0.08 = subtle. 0.2 = noticeably erratic.
@export var wander_strength: float = 0.08
## How often (seconds) the wander target re-randomises.
@export var wander_interval: float = 0.6

var rubber_band_target: Node2D = null  ## set from Game.gd to the player car

var _waypoints: Array[Vector2] = []
var _current_wp: int = 0
var _wander: float = 0.0
var _wander_timer: float = 0.0


func set_waypoints(positions: Array[Vector2]) -> void:
	_waypoints = positions
	# Randomise starting wander so cars aren't in sync from frame 1
	_wander = randf_range(-wander_strength, wander_strength)
	_wander_timer = randf_range(0.0, wander_interval)
	_start_at_nearest()


func _physics_process(delta: float) -> void:
	_update_wander(delta)

	if _waypoints.is_empty():
		return
	var car_pos    := (get_parent() as Node2D).global_position
	var current_pos := _waypoints[_current_wp]
	var next_pos    := _waypoints[(_current_wp + 1) % _waypoints.size()]
	var path_dir    := (next_pos - current_pos).normalized()
	if path_dir.dot(car_pos - current_pos) > 0.0:
		_current_wp = (_current_wp + 1) % _waypoints.size()


func get_steer() -> float:
	if _waypoints.is_empty():
		return 0.0
	var car   := get_parent() as Node2D
	var to_wp := (_waypoints[_current_wp] - car.global_position).normalized()
	var forward := Vector2(0.0, -1.0).rotated(car.rotation)
	return clampf(forward.cross(to_wp) * steer_gain + _wander, -1.0, 1.0)


func get_throttle() -> float:
	var sharpness := _corner_sharpness_ahead()
	var speed_f   := _speed_factor()
	# At higher speed, throttle is cut more aggressively before corners
	var throttle  := clampf(1.0 - sharpness * (1.5 + speed_f * 2.5), 0.2, 1.0)
	return clampf(throttle * (1.0 + _rubber_band_boost()), 0.0, 1.0)


func get_brake() -> float:
	var sharpness := _corner_sharpness_ahead()
	var speed_f   := _speed_factor()
	# Brake proportional to both corner sharpness and how fast we're going
	return clampf(sharpness * speed_f * 2.2 - 0.25, 0.0, 1.0)


# --- Private ---

func _update_wander(delta: float) -> void:
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander = randf_range(-wander_strength, wander_strength)
		_wander_timer = wander_interval


func _rubber_band_boost() -> float:
	if rubber_band_target == null or rubber_band_strength <= 0.0:
		return 0.0
	var car_pos    := (get_parent() as Node2D).global_position
	var target_pos := rubber_band_target.global_position
	var gap        := car_pos.distance_to(target_pos) - rubber_band_distance
	if gap <= 0.0:
		return 0.0
	# Scale boost with how far behind, capped at rubber_band_strength
	return minf(gap / rubber_band_distance * rubber_band_strength, rubber_band_strength)


func _corner_sharpness_ahead() -> float:
	## Returns the sharpest corner within lookahead_count waypoints ahead.
	if _waypoints.size() < 3:
		return 0.0
	var max_sharpness := 0.0
	for i in lookahead_count:
		var a := (_current_wp + i)     % _waypoints.size()
		var b := (_current_wp + i + 1) % _waypoints.size()
		var c := (_current_wp + i + 2) % _waypoints.size()
		var dir1 := (_waypoints[b] - _waypoints[a]).normalized()
		var dir2 := (_waypoints[c] - _waypoints[b]).normalized()
		var s    := clampf((1.0 - dir1.dot(dir2)) * 0.5, 0.0, 1.0)
		if s > max_sharpness:
			max_sharpness = s
	return max_sharpness


func _speed_factor() -> float:
	## 0.0 at rest, 1.0 at max_speed. Used to scale braking intensity.
	var car := get_parent() as CarPhysics
	return clampf(absf(car.forward_speed) / car.max_speed, 0.0, 1.0)


func _start_at_nearest() -> void:
	if _waypoints.is_empty():
		return
	var car_pos := (get_parent() as Node2D).global_position
	var nearest := 0
	var nearest_dist := INF
	for i in _waypoints.size():
		var d := car_pos.distance_to(_waypoints[i])
		if d < nearest_dist:
			nearest_dist = d
			nearest = i
	_current_wp = nearest
