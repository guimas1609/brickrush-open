@tool
class_name VehicleConfig
extends Resource

@export var mass_kg: float = 800.0
@export var engine_force: float = 10500.0
@export var engine_falloff_exponent: float = 1.0
@export var brake_force: float = 22000.0
@export_range(0.5,0.75) var front_brake_bias: float = 0.60
@export var brake_response: float = 2000.0
@export var maximum_speed: float = 80.0
@export var reverse_maximum_speed: float = 7.0
@export var reverse_force: float = 4000.0
@export var direction_change_delay: float = 0.35
@export var steering_angle: float = 0.42
@export var steering_rate: float = 1.2
@export var spring_rate: float = 48000.0
@export var damping: float = 5200.0
@export var suspension_rest: float = 0.42
@export var wheel_radius: float = 0.34
@export var tire_grip: float = 1.45
@export var lateral_response: float = 1800.0
@export_group("Keyboard stability")
@export_range(0.1, 1.0) var traction_fraction: float = 0.94
@export var throttle_response: float = 4.0
@export var stability_yaw_gain: float = 6500.0
@export var stability_slip_gain: float = 9.0
@export var stability_torque_limit: float = 4000.0
@export var resting_speed: float = 0.25
@export var resting_response: float = 5000.0
@export var parking_hold_speed: float = 1.5
@export var parking_response: float = 15000.0
@export_group("Automatic transmission")
@export var idle_rpm: float = 3500.0
@export var redline_rpm: float = 15500.0
@export var final_drive: float = 4.0
@export var gear_ratios: PackedFloat32Array = PackedFloat32Array([4.0, 3.0, 2.35, 1.9, 1.6, 1.38])
@export var shift_up_rpm: float = 14200.0
@export var shift_down_rpm: float = 8500.0
@export var shift_interval: float = 0.45
@export var rpm_response: float = 8.0
@export_group("Aerodynamics")
@export var drag: float = 0.48
@export var front_downforce: float = 1.0
@export var rear_downforce: float = 1.4

