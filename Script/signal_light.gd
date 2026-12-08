class_name SignalLight
extends StaticBody3D

@export var mesh: MeshInstance3D

var _green_material: StandardMaterial3D
var _red_material: StandardMaterial3D


func _ready() -> void:
	_green_material = _create_signal_material(Color.GREEN)
	_red_material = _create_signal_material(Color.RED)


func change_color(is_green: bool) -> void:
	if not is_instance_valid(mesh):
		return
	mesh.set_surface_override_material(0, _green_material if is_green else _red_material)


func _create_signal_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.8
	return mat
