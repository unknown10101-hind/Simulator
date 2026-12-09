class_name AllLanesVehicleSpawner
extends VehicleSpawner


func _ready() -> void:
	checkPointNum = maxi(1, spawnPoint.size())
	super._ready()


func _get_active_lane_count() -> int:
	return spawnPoint.size()
