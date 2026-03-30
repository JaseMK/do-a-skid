extends Node2D

const CarScene              := preload("res://scenes/car/Car.tscn")
const AICarScene            := preload("res://scenes/car/AICar.tscn")
const TrackScene            := preload("res://scenes/track/Track01.tscn")
const HUDScene              := preload("res://scenes/ui/HUD.tscn")
const CountdownOverlayScene := preload("res://scenes/ui/CountdownOverlay.tscn")
const ResultsScreenScene    := preload("res://scenes/ui/ResultsScreen.tscn")
const AI_TEXTURES := [
	preload("res://assets/sprites/car2.png"),
	preload("res://assets/sprites/car3.png"),
]

const ARENA_W        := 2200.0
const ARENA_H        := 2100.0
const WALL_THICKNESS := 40.0

## Number of AI opponents (max 5).
@export var ai_car_count: int = 3

@onready var skidmark_layer: SkidmarkLayer = $SkidmarkLayer

const AI_START_OFFSETS := [
	Vector2( 50.0,  80.0),
	Vector2(-50.0, 160.0),
	Vector2( 50.0, 240.0),
	Vector2(-50.0, 320.0),
	Vector2( 50.0, 400.0),
]


func _ready() -> void:
	var track           := _load_track()
	_build_boundary_walls()

	var checkpoints_node := track.get_node("Checkpoints")
	var player_lc        := checkpoints_node as LapCounter
	var waypoints        := _get_waypoints(track)

	var car              := _spawn_player_car(track)
	player_lc.tracked_car = car  # ignore AI crossings on the player counter

	var ai_cars          := _spawn_ai_cars(track, waypoints, car)
	var ai_lcs           := _create_ai_lap_counters(ai_cars, checkpoints_node, player_lc.total_laps)

	var all_cars: Array[CarPhysics] = []
	all_cars.append(car)
	all_cars.append_array(ai_cars)

	var all_lcs: Array = [player_lc]
	all_lcs.append_array(ai_lcs)

	var labels: Array[String] = ["You"]
	for i in ai_cars.size():
		labels.append("CPU %d" % (i + 1))

	var hud      := _spawn_hud(player_lc)
	var countdown := _spawn_scene(CountdownOverlayScene)
	var results  := _spawn_scene(ResultsScreenScene)

	var race_manager := RaceManager.new()
	add_child(race_manager)
	race_manager.setup(all_cars, all_lcs, labels, hud, results)
	race_manager.begin_countdown(countdown)


func _load_track() -> Node2D:
	var track: Node2D = TrackScene.instantiate()
	add_child(track)
	return track


func _get_waypoints(track: Node2D) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	var wp_node := track.get_node_or_null("Waypoints")
	if wp_node == null:
		push_warning("Game: no Waypoints node on track — AI cars will not move")
		return positions
	for child in wp_node.get_children():
		if child is Marker2D:
			positions.append(child.global_position)
	return positions


func _spawn_player_car(track: Node2D) -> CarPhysics:
	var tilemap := track.get_node("TileMap") as TileMap
	var car: CarPhysics = CarScene.instantiate()
	car.position = Vector2(0.0, 400.0)
	car.skidmark_layer = skidmark_layer
	car.tilemap = tilemap
	add_child(car)
	return car


func _spawn_ai_cars(track: Node2D, waypoints: Array[Vector2], player: CarPhysics) -> Array[CarPhysics]:
	var ai_cars: Array[CarPhysics] = []
	if waypoints.is_empty():
		return ai_cars
	var tilemap := track.get_node("TileMap") as TileMap
	var player_start := Vector2(0.0, 400.0)
	for i in min(ai_car_count, AI_START_OFFSETS.size()):
		var car: CarPhysics = AICarScene.instantiate()
		car.position = player_start + AI_START_OFFSETS[i]
		car.skidmark_layer = skidmark_layer
		car.tilemap = tilemap
		add_child(car)
		var sprite := car.get_node("Sprite2D") as Sprite2D
		sprite.texture = AI_TEXTURES[i % AI_TEXTURES.size()]
		var ai_input := car.get_node("AIInput") as AIInput
		ai_input.rubber_band_target = player
		ai_input.set_waypoints(waypoints)
		ai_cars.append(car)
	return ai_cars


func _create_ai_lap_counters(ai_cars: Array[CarPhysics], checkpoints_node: Node, total_laps: int) -> Array:
	var lcs := []
	for car in ai_cars:
		var lc := LapCounter.new()
		lc.total_laps = total_laps
		lc.tracked_car = car
		add_child(lc)
		lc.connect_to_checkpoint_node(checkpoints_node)
		lcs.append(lc)
	return lcs


func _spawn_hud(lap_counter: Node) -> HUD:
	var hud: HUD = HUDScene.instantiate()
	add_child(hud)
	hud.connect_to_lap_counter(lap_counter)
	return hud


func _spawn_scene(scene: PackedScene) -> Node:
	var node := scene.instantiate()
	add_child(node)
	return node


func _build_boundary_walls() -> void:
	var hw := ARENA_W * 0.5
	var hh := ARENA_H * 0.5
	_add_wall(Vector2(0.0, -hh - WALL_THICKNESS * 0.5), Vector2(ARENA_W + WALL_THICKNESS * 2, WALL_THICKNESS))
	_add_wall(Vector2(0.0,  hh + WALL_THICKNESS * 0.5), Vector2(ARENA_W + WALL_THICKNESS * 2, WALL_THICKNESS))
	_add_wall(Vector2(-hw - WALL_THICKNESS * 0.5, 0.0), Vector2(WALL_THICKNESS, ARENA_H))
	_add_wall(Vector2( hw + WALL_THICKNESS * 0.5, 0.0), Vector2(WALL_THICKNESS, ARENA_H))


func _add_wall(pos: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = pos
	var coll := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	coll.shape = shape
	body.add_child(coll)
	add_child(body)
