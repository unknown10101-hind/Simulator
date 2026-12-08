
class_name DayNightCycle
extends Node3D

@export_group("Dependencies")
@export var world_environment: WorldEnvironment
@export var directional_light: DirectionalLight3D

@export_group("Time Settings")
@export_range(0.0, 24.0, 0.05) var current_time: float = 10.5
@export var cycle_duration: float = 180.0
@export var automatic_cycle: bool = true
@export var paused: bool = false

@export_group("Lighting")
@export var day_light_energy: float = 1.15
@export var sunset_light_energy: float = 0.65
@export var night_light_energy: float = 1.0
@export var day_ambient_energy: float = 0.55
@export var night_ambient_energy: float = 0.22

@export_group("Clouds & Stars")
@export_range(0.0, 0.2, 0.001) var cloud_speed: float = 0.05
@export_range(0.0, 1.0, 0.01) var cloud_coverage: float = 0.65
@export_range(0.0, 2.0, 0.05) var cloud_density: float = 0.5
@export_range(0.0, 3.0, 0.05) var star_intensity: float = 3.0

var _sky_material: ShaderMaterial


func _ready() -> void:
	_cache_sky_material()
	_apply_cycle()


func _process(delta: float) -> void:
	if automatic_cycle and not paused and cycle_duration > 0.0:
		current_time = fposmod(
			current_time + (24.0 / cycle_duration) * delta,
			24.0
		)

	_apply_cycle()


func _cache_sky_material() -> void:
	_sky_material = null

	if not is_instance_valid(world_environment):
		return

	var env := world_environment.environment

	if env == null or env.sky == null:
		return

	if env.sky.sky_material is ShaderMaterial:
		_sky_material = env.sky.sky_material as ShaderMaterial


func _apply_cycle() -> void:
	if not is_instance_valid(world_environment):
		return

	if world_environment.environment == null:
		return

	var env := world_environment.environment

	var sun_angle_rad := deg_to_rad((current_time - 6.0) * 15.0)
	var sun_height := sin(sun_angle_rad)

	var night_factor := 1.0 - smoothstep(-0.22, 0.12, sun_height)

	var sunset_factor := clampf(
		1.0 - absf(sun_height) / 0.32,
		0.0,
		1.0
	) * (1.0 - night_factor * 0.7)

	var sun_dir := Vector3(
		0.35,
		sun_height,
		-cos(sun_angle_rad)
	).normalized()

	var moon_dir := -sun_dir

	_update_directional_light(
		sun_dir,
		moon_dir,
		night_factor,
		sunset_factor
	)

	_update_environment(
		env,
		night_factor
	)

	_update_sky_shader(
		moon_dir,
		night_factor,
		sunset_factor
	)


func _update_directional_light(
	sun_dir: Vector3,
	moon_dir: Vector3,
	night_factor: float,
	sunset_factor: float
) -> void:

	if not is_instance_valid(directional_light):
		return

	var light := directional_light

	var sun_color := Color(1.0, 0.96, 0.88).lerp(
		Color(1.0, 0.56, 0.28),
		sunset_factor
	)

	var sun_energy := lerpf(
		day_light_energy,
		sunset_light_energy,
		sunset_factor
	) * (1.0 - night_factor)

	var moon_energy := night_light_energy * smoothstep(
		0.65,
		0.9,
		night_factor
	)

	if night_factor < 0.65:
		light.look_at_from_position(
			sun_dir * 20.0,
			Vector3.ZERO,
			Vector3.UP
		)

		light.light_color = sun_color
		light.light_energy = sun_energy
		light.shadow_opacity = lerpf(
			0.65,
			0.35,
			night_factor
		)
	else:
		light.look_at_from_position(
			moon_dir * 20.0,
			Vector3.ZERO,
			Vector3.UP
		)

		light.light_color = Color(0.62, 0.74, 0.98)
		light.light_energy = moon_energy
		light.shadow_opacity = 0.28


func _update_environment(
	env: Environment,
	night_factor: float
) -> void:

	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY

	env.ambient_light_sky_contribution = lerpf(
		0.65,
		0.35,
		night_factor
	)

	env.ambient_light_energy = lerpf(
		day_ambient_energy,
		night_ambient_energy,
		night_factor
	)


func _update_sky_shader(
	moon_dir: Vector3,
	night_factor: float,
	sunset_factor: float
) -> void:
	if not is_instance_valid(_sky_material):
		_cache_sky_material()

	if not is_instance_valid(_sky_material):
		return

	var current_cloud_density := lerpf(
		cloud_density,
		2.0,
		night_factor
	)

	_sky_material.set_shader_parameter("night_factor", night_factor)
	_sky_material.set_shader_parameter("sunset_factor", sunset_factor)
	_sky_material.set_shader_parameter("moon_direction", moon_dir)
	_sky_material.set_shader_parameter("cloud_speed", cloud_speed)
	_sky_material.set_shader_parameter("cloud_coverage", cloud_coverage)
	_sky_material.set_shader_parameter("cloud_density", current_cloud_density)
	_sky_material.set_shader_parameter("star_intensity", star_intensity)


func set_time(hour: float) -> void:
	current_time = fposmod(hour, 24.0)
	_apply_cycle()


func set_cycle_paused(value: bool) -> void:
	paused = value


func get_formatted_time() -> String:
	var hours := int(current_time)
	var minutes := int((current_time - hours) * 60.0)

	var period := "AM" if hours < 12 else "PM"
	var display_hour := hours % 12

	if display_hour == 0:
		display_hour = 12

	return "%02d:%02d %s" % [
		display_hour,
		minutes,
		period
	]
