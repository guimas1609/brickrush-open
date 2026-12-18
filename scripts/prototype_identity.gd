class_name PrototypeIdentity
extends Resource

@export var prototype_name: String = "P16.1"
@export var primary: Color = Color("a80d20")
@export var accent: Color = Color("bd9144")
@export_range(0,1) var accent_metallic: float = 0.65
@export_range(0,1) var paint_roughness: float = 0.36
@export_range(0,1) var accent_roughness: float = 0.30
@export var model_script: Script
@export_range(1.0,1.5) var length_scale: float = 1.0
# Independent driver palette, used by the lightweight minifigure-inspired cockpit.
@export var pilot_suit: Color = Color("c43339")
@export var pilot_helmet: Color = Color("f4f4ed")
@export_range(0, 1) var pilot_outfit: int = 0
@export var pilot_visor: Color = Color("182831")
@export var pilot_skin: Color = Color("ecc137")

# Player-only garage customization; default identities and AI remain unchanged.
var garage_nickname := ""
var garage_text_color := Color.WHITE
var garage_text_offset := 0.0
var garage_text_scale := 1.0

var garage_tire_color := Color("1b1c20")
var garage_helmet_style := 0

var garage_gradient_enabled := false
var garage_gradient_end := Color("1463ce")
var garage_icon_path := ""
var garage_icon_data := ""
var garage_roof_accessory := 0
var garage_fire := false
