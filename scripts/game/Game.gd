extends Node2D

const CarScene   := preload("res://scenes/car/Car.tscn")
const TrackScene := preload("res://scenes/track/Track01.tscn")
const HUDScene   := preload("res://scenes/ui/HUD.tscn")

# Arena boundary walls — sized to contain the 4× scaled track (512×480 → 2048×1920)
const ARENA_W        := 2200.0
const ARENA_H        := 2100.0
const WALL_THICKNESS := 40.0

@onready var skidmark_layer: SkidmarkLayer = $SkidmarkLayer


func _ready() -> void:
	var track := _load_track()
	_build_boundary_walls()
	_spawn_player_car(track)
	_spawn_hud(track)


func _load_track() -> Node2D:
	var track: Node2D = TrackScene.instantiate()
	add_child(track)
	return track


func _build_boundary_walls() -> void:
	# Temporary arena walls — will be replaced once Track01 has its own collision.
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


func _spawn_hud(track: Node2D) -> void:
	var hud := HUDScene.instantiate()
	add_child(hud)
	var lap_counter := track.get_node("Checkpoints")
	hud.connect_to_lap_counter(lap_counter)


func _spawn_player_car(track: Node2D) -> void:
	var tilemap := track.get_node("TileMap") as TileMap
	var car: CarPhysics = CarScene.instantiate()
	car.position = Vector2(0.0, 400.0)  # roughly centre-bottom of the scaled track
	car.skidmark_layer = skidmark_layer
	car.tilemap = tilemap
	add_child(car)
