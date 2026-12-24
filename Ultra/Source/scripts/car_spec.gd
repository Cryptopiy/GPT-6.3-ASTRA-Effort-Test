extends Resource

# SI units, except advertised km/h, horsepower, engine rpm and steering degrees.
@export var title: String
@export var tier: String
@export var drive: String
@export var model_path: String
@export var color: Color
@export var dimensions: Vector3
@export var half_base: float
@export var radius: float
@export var cockpit: Vector3
@export var mass: float
@export var center: Vector3
@export var power: float
@export var top_speed: float
@export var redline: float
@export var tone: float
# Torque in Nm at equal fractions of redline rpm. Index 0 of ratios is reverse.
@export var torque: PackedFloat32Array
@export var ratios: PackedFloat32Array
@export var final_drive: float
@export var front_split: float
@export var lsd: float
@export var steer_lock: float
@export var spring: float
@export var damping: float
@export var travel: float
@export var bar: float
@export var brake_g: float
@export var bias: float
@export var drag: float
@export var downforce: float
# Peak grip coefficients in the same surface order as pavement.tres.
@export var grip: PackedFloat32Array
@export var tail: float
