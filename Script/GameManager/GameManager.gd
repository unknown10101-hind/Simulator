class_name GameManagerRoot
extends Node

const FIRST_WAY_SPAWNER_SCRIPT: Script = preload("res://Script/SpawnVehicles.gd")
const UNLOCKED_SPAWNER_SCRIPT: Script = preload("res://Script/AllLanesVehicleSpawner.gd")

const FIRST_WAY_SPAWN_POINTS: Array[Vector3] = [
	Vector3(-1.5, 1.25, -150.0),
	Vector3(-11.5, 1.25, -150.0),
	Vector3(-21.5, 1.25, -150.0),
	Vector3(-31.5, 1.25, -150.0)
]

const SECOND_WAY_SPAWN_POINTS: Array[Vector3] = [
	Vector3(-41.5, 1.25, 150.0),
	Vector3(-51.5, 1.25, 150.0),
	Vector3(-61.5, 1.25, 150.0),
	Vector3(-71.5, 1.25, 150.0)
]

@export var Managers: Dictionary[String, Script] = {
	"firstwayVehicleSpawner": FIRST_WAY_SPAWNER_SCRIPT,
	"secondwayVehicleSpawner": UNLOCKED_SPAWNER_SCRIPT
}

var _loaded_managers: Dictionary[String, Node] = {}


func _ready() -> void:
	_load_managers()


func _load_managers() -> void:
	for manager_name in Managers:
		var manager_script: Script = Managers[manager_name]
		if manager_script == null:
			continue

		var node := Node3D.new()
		node.name = manager_name
		node.set_script(manager_script)

		if manager_name == "firstwayVehicleSpawner":
			node.spawnPoint = FIRST_WAY_SPAWN_POINTS.duplicate()
			node.spawn_rotation = Vector3.ZERO
			node.checkPointNum = 1
		elif manager_name == "secondwayVehicleSpawner":
			node.spawnPoint = SECOND_WAY_SPAWN_POINTS.duplicate()
			node.spawn_rotation = Vector3(0.0, PI, 0.0)

		add_child(node)
		_loaded_managers[manager_name] = node


func get_manager(manager_name: String) -> Node:
	return _loaded_managers.get(manager_name, null)
