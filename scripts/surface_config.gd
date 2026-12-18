@tool
class_name SurfaceConfig
extends Resource

@export var grip: float = 1.0
@export var rolling_resistance: float = 0.015
@export_range(0.0, 1.0) var moisture_multiplier: float = 1.0
