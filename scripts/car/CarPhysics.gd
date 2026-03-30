class_name CarPhysics
extends RigidBody2D

## Top-down car physics using RigidBody2D.
##
## Key mechanic: lateral friction is reduced on dirt (current_grip low),
## allowing the car to slide sideways. The slide feel is entirely driven by
## the lateral_correction_strength parameter multiplied by current_grip.
##
## Input is provided by a sibling node implementing get_throttle/get_brake/get_steer.
## Surface grip is updated by the SurfaceDetector Area2D child.

# --- Tuning parameters (adjust in Inspector) ---

## Forward engine force in pixels/s² (effectively, since mass defaults to 1)
@export var engine_force: float = 750.0
## Braking deceleration force
@export var brake_force: float = 450.0
## Hard speed cap (pixels/s). ~700 ≈ 170 km/h at our scale.
@export var max_speed: float = 700.0
## Maximum angular velocity when steering at full lock (radians/s)
@export var max_steer_rate: float = 8.2
## How quickly angular velocity reaches its target (0=sluggish, 1=instant)
@export var steer_response: float = 0.38
## Fraction of lateral velocity removed per physics tick ON TARMAC.
## This is the single slide-feel dial for tarmac:
##   0.40 = grippy (most lateral vel gone in ~4 frames)
##   0.20 = fun slidey (gone in ~8 frames)  ← good starting point
##   0.08 = very drifty tarmac
@export var lateral_correction_strength: float = 0.02
## Leave at 1.0 — tarmac is the reference surface.
## Lowering this makes EVERYTHING more slidey without changing the dirt contrast.
@export var tarmac_grip: float = 1.0
## Bounciness on collision with other cars or walls (0.0 = dead stop, 1.0 = full elastic bounce).
## Small values (0.1–0.2) give a satisfying nudge without chaos.
@export var bounce: float = 0.7
## Dirt grip as a fraction of tarmac (0.0–1.0).
## Effective dirt correction = lateral_correction_strength * dirt_grip.
##   0.25 = noticeably slidey dirt, still some control
##   0.12 = big drifts, hard to catch
@export var dirt_grip: float = 0.10

# --- Runtime state (read-only from outside) ---
var current_grip: float = 1.0
var forward_speed: float = 0.0  ## Signed: positive = moving forward
var lateral_speed: float = 0.0  ## Signed: positive = sliding right
var locked: bool = false         ## When true, all input is suppressed (countdown / race end)

# --- External references (set from parent scene after instantiate) ---
var skidmark_layer: SkidmarkLayer = null
var tilemap: TileMap = null  ## Surface grip is read from this each frame

# --- Private ---
var _throttle: float = 0.0
var _brake: float = 0.0
var _steer: float = 0.0
var _input_handler: Node = null
var _skidmark_emitter: SkidmarkEmitter = null


func _ready() -> void:
	gravity_scale = 0.0
	linear_damp = 0.0
	angular_damp = 12.0
	lock_rotation = false
	can_sleep = false  # prevent physics engine sleeping the body (would stop _integrate_forces)
	collision_layer = 1  # all cars live on layer 1 so they collide with each other
	collision_mask  = 3  # detect other cars (layer 1) and walls (layer 2)
	var mat := PhysicsMaterial.new()
	mat.bounce = bounce
	physics_material_override = mat

	for child in get_children():
		if child.has_method("get_throttle"):
			_input_handler = child
			break
	_skidmark_emitter = $SkidmarkEmitter
	_skidmark_emitter.skidmark_layer = skidmark_layer


func set_skidmark_layer(layer: SkidmarkLayer) -> void:
	skidmark_layer = layer
	if _skidmark_emitter:
		_skidmark_emitter.skidmark_layer = layer


func _physics_process(_delta: float) -> void:
	if _input_handler == null:
		push_error("CarPhysics: _input_handler is null — PlayerInput node missing?")
		return
	# Cache inputs so _integrate_forces can read them safely
	if locked:
		_throttle = 0.0
		_brake = 0.0
		_steer = 0.0
	else:
		_throttle = _input_handler.get_throttle()
		_brake = _input_handler.get_brake()
		_steer = _input_handler.get_steer()
	# Query surface grip here (main thread, safe to access scene nodes)
	current_grip = _get_surface_grip(global_position)


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	var dt: float = state.step

	# Car's local axes in world space
	var forward: Vector2 = -state.transform.y   # sprite faces up = local -Y is forward
	var right: Vector2 = state.transform.x

	# Decompose velocity into car-local axes
	forward_speed = state.linear_velocity.dot(forward)
	lateral_speed = state.linear_velocity.dot(right)

	# ----------------------------------------------------------------
	# 1. Lateral friction — the core of the slide mechanic
	# ----------------------------------------------------------------
	var grip_correction: float = lateral_correction_strength * current_grip
	state.linear_velocity -= right * lateral_speed * grip_correction

	# ----------------------------------------------------------------
	# 2. Engine force
	# ----------------------------------------------------------------
	var effective_throttle := _throttle
	var effective_brake := _brake

	# At near-zero speed with brake held: enter reverse
	if absf(forward_speed) < 15.0 and effective_brake > 0.0:
		effective_throttle = -effective_brake * 0.55  # reverse at 55% power
		effective_brake = 0.0

	if absf(effective_throttle) > 0.0:
		state.linear_velocity += forward * engine_force * effective_throttle * dt

	# ----------------------------------------------------------------
	# 3. Braking
	# ----------------------------------------------------------------
	if effective_brake > 0.0 and absf(forward_speed) > 15.0:
		# Oppose current forward motion
		state.linear_velocity -= forward * brake_force * effective_brake * dt * signf(forward_speed)

	# ----------------------------------------------------------------
	# 4. Speed cap
	# ----------------------------------------------------------------
	var speed := state.linear_velocity.length()
	if speed > max_speed:
		state.linear_velocity = state.linear_velocity * (max_speed / speed)

	# Small rolling resistance to prevent infinite coasting
	if absf(effective_throttle) < 0.05 and effective_brake < 0.05:
		state.linear_velocity *= 1.0 - (0.6 * dt)

	# ----------------------------------------------------------------
	# 5. Steering
	# ----------------------------------------------------------------
	# A base rotation rate is always available (allows spinning on the spot).
	# At speed it blends up to the full rate, which also flips for reverse.
	var speed_factor := clampf(absf(forward_speed) / 180.0, 0.0, 1.0)
	var directional_rate := _steer * max_steer_rate * speed_factor * signf(forward_speed)
	var stationary_rate := _steer * max_steer_rate * 0.35  # always-on base spin rate
	var target_angular: float = lerpf(stationary_rate, directional_rate, speed_factor)
	state.angular_velocity = lerpf(state.angular_velocity, target_angular, steer_response)

	# ----------------------------------------------------------------
	# 6. Skidmark emission
	# ----------------------------------------------------------------
	_skidmark_emitter.update(lateral_speed, forward_speed, _brake, state.transform.origin)


# --- Surface detection via TileMap ---

func _get_surface_grip(world_pos: Vector2) -> float:
	if tilemap == null:
		return tarmac_grip
	var local_pos := tilemap.to_local(world_pos)
	var tile_coords := tilemap.local_to_map(local_pos)
	var tile_data := tilemap.get_cell_tile_data(0, tile_coords)
	if tile_data == null:
		return tarmac_grip  # no tile placed here — treat as default surface
	var grip_value: float = tile_data.get_custom_data("grip")
	# A grip of 0.0 means the tile exists but hasn't been assigned a value yet
	return grip_value if grip_value > 0.0 else tarmac_grip
