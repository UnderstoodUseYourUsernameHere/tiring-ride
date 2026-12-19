extends Node2D

@export var layer_count: int = 4
@export var world_seed: int = 144059

var layers: Array[MountainLayer] = []

func _ready() -> void:
	for i in range(layer_count):
		var layer := MountainLayer.new()
		layer.name = "MountainLayer_%d" % i
		layer.setup(i, layer_count, world_seed)
		add_child(layer)
		layers.append(layer)
