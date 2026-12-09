class_name TollDoor
extends StaticBody3D

@export var anim: AnimationPlayer
@export var is_open: bool = false

var is_anim: bool = false


func open_gate() -> void:
	if is_anim:
		return

	is_open = not is_open
	if is_instance_valid(anim):
		is_anim = true
		anim.play("Gate_Open" if is_open else "Gate_Close")


func _animation_finished(_anim_name: StringName) -> void:
	is_anim = false
