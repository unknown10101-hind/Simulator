class_name TollPcUI
extends Control

@export_group("Dependencies")
@export var vehicleType: Label
@export var vehicleNumber: Label
@export var amount: Label
@export var first_screen: Control
@export var second_screen: Control
@export var toll_gate: TollGate


func _ready() -> void:
	if not is_instance_valid(first_screen):
		first_screen = get_node_or_null("Panel/FirstScreen")
	if not is_instance_valid(second_screen):
		second_screen = get_node_or_null("Panel/SecondScreen")


func open_gate() -> void:
	if is_instance_valid(toll_gate) and toll_gate.is_vehicle and not toll_gate.is_open:
		toll_gate.gate_open()


func assign_values(dictionary: Dictionary) -> void:
	_set_screens(true, false)

	if is_instance_valid(vehicleType):
		vehicleType.text = str(dictionary.get("vehicle_type", ""))
	if is_instance_valid(vehicleNumber):
		vehicleNumber.text = str(dictionary.get("vehicle_number", ""))
	if is_instance_valid(amount):
		amount.text = "₹%d" % int(dictionary.get("amount", 0))

	_request_viewport_update()


func show_gate_opening() -> void:
	_set_screens(false, true)
	_request_viewport_update()


func clear_screen() -> void:
	_set_screens(true, false)

	if is_instance_valid(vehicleType):
		vehicleType.text = ""
	if is_instance_valid(vehicleNumber):
		vehicleNumber.text = ""
	if is_instance_valid(amount):
		amount.text = "₹0"

	_request_viewport_update()


func _set_screens(show_first: bool, show_second: bool) -> void:
	if is_instance_valid(first_screen):
		first_screen.visible = show_first
	if is_instance_valid(second_screen):
		second_screen.visible = show_second


func _request_viewport_update() -> void:
	var vp := get_viewport() as SubViewport
	if is_instance_valid(vp) and vp.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _on_button_pressed() -> void:
	open_gate()


func _on_employee_btn_pressed() -> void:
	print("Employee Btn")


func _on_toll_btn_pressed() -> void:
	print("Toll Btn")
