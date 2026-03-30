class_name Checkpoint
extends Area2D

## A single checkpoint zone. Place these as children of a LapCounter node,
## numbered in order around the track. Checkpoint 0 is the start/finish line.

@export var checkpoint_index: int = 0

signal car_passed(index: int, car: Node)


func _ready() -> void:
	collision_layer = 0   # checkpoints don't need to be detected by others
	collision_mask = 1    # detect the car (RigidBody2D on layer 1)
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if body is CarPhysics:
		car_passed.emit(checkpoint_index, body)
