class_name EnvironmentLook
extends Resource

@export var exposure: float = 0.86
@export var sky_energy: float = 0.32
@export var ambient_energy: float = 0.70
@export var sun_energy: float = 0.36
@export var fog_density: float = 0.0015
@export var volumetric_density: float = 0.0018
@export var lamp_energy: float = 14.0
@export var lamp_range: float = 29.0
@export var shadow_distance: float = 38.0
@export_range(0,3) var shadow_lamps: int = 3
@export var reflection_resolution: int = 256
@export var ssr_steps: int = 24
@export var panorama_radius: float = 380.0
@export var panorama_height: float = 90.0
