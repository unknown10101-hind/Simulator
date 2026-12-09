class_name TollPC
extends StaticBody3D

@export_group("Dependencies")
@export var pc_screen_mesh: MeshInstance3D
@export var sub_viewport: SubViewport


func _ready() -> void:
	if not is_instance_valid(pc_screen_mesh):
		pc_screen_mesh = get_node_or_null("PC/PC_Screen")
	if not is_instance_valid(sub_viewport):
		sub_viewport = get_node_or_null("SubViewport")

	if is_instance_valid(sub_viewport):
		sub_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		if is_instance_valid(pc_screen_mesh):
			var mat := StandardMaterial3D.new()
			mat.albedo_texture = sub_viewport.get_texture()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			pc_screen_mesh.set_surface_override_material(0, mat)


func get_sub_viewport() -> SubViewport:
	return sub_viewport
