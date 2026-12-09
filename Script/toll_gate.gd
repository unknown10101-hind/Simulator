class_name TollGate
extends Node3D

const TOLL_RATES: Dictionary[String, int] = {
	"Car": 100,
	"Bus": 200,
	"Truck": 300
}
const DEFAULT_TOLL_RATE := 250

@export_group("Dependencies")
@export var anim: AnimationPlayer
@export var pc_screen: TollPcUI
@export var signallight: SignalLight

@export_group("Automation")
@export var auto_open: bool = false
@export var auto_open_delay: float = 0.8

var is_open: bool = false
var is_vehicle: bool = false
var receipt_data: Dictionary = {
	"vehicle_type": "",
	"vehicle_number": "",
	"amount": 0
}


func gate_open() -> void:
	if not is_vehicle or is_open:
		return

	is_open = true
	if is_instance_valid(anim):
		anim.play("Gate_Open")
	if is_instance_valid(signallight):
		signallight.change_color(true)
	if is_instance_valid(pc_screen):
		pc_screen.show_gate_opening()


func _body_entered(body: Node3D) -> void:
	if body is not Vehicle:
		return

	var vehicle := body as Vehicle
	var toll_amount: int = TOLL_RATES.get(vehicle.vehicle_type, DEFAULT_TOLL_RATE)

	receipt_data = {
		"vehicle_type": vehicle.vehicle_type,
		"vehicle_number": vehicle.vehicle_number,
		"amount": toll_amount
	}

	if is_instance_valid(pc_screen):
		pc_screen.assign_values(receipt_data)
	is_vehicle = true

	if auto_open:
		_auto_open_gate()


func _auto_open_gate() -> void:
	if auto_open_delay > 0.0:
		await get_tree().create_timer(auto_open_delay).timeout
	if is_inside_tree() and is_vehicle and not is_open:
		gate_open()


func _body_exited(body: Node3D) -> void:
	if body is not Vehicle:
		return

	is_vehicle = false
	is_open = false

	if is_instance_valid(signallight):
		signallight.change_color(false)
	if is_instance_valid(anim):
		anim.play("Gate_Close")
	if is_instance_valid(pc_screen):
		pc_screen.clear_screen()
