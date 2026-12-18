extends "res://scripts/session.gd"

var assembly: PrototypeAssembly
var sector: Label
var previous_msaa: int
var previous_taa: bool

func _create_track() -> RacingTrack: return preload("res://scripts/egypt_track.gd").new()
func _use_prototype_visuals() -> bool: return true
func _configure_car_geometry(vehicle: RacingCar) -> void: vehicle.geometry_length_scale=1.12

func _ready() -> void:
	previous_msaa=get_viewport().msaa_3d; previous_taa=get_viewport().use_taa
	GameSelection.apply_graphics(get_viewport())
	super._ready()
	DisplayServer.window_set_title("Brick Rush - Circuito das Pirâmides")
	assembly=PrototypeAssembly.new(); assembly.car=car; assembly.identity=GameSelection.selected_identity() if GameSelection.launched_from_menu else preload("res://resources/p164_identity.tres"); GameSelection.launched_from_menu=false; car.add_child(assembly); assembly.configure_camera(cameras)
	var crash := preload("res://scripts/lego_crash.gd").new()
	crash.name = "LegoCrash"
	crash.car = car; crash.model = assembly.model; crash.cameras = cameras; crash.recovery_owner = self
	car.add_child(crash)
	cameras.chase.far=7500; cameras.distant.far=7500; cameras.cockpit.far=7500; cameras.set_view(1)
	GameSelection.apply_shadow_quality()
	var scenery:=preload("res://scripts/egypt_scenery.gd").new(); add_child(scenery); scenery.setup(track,car,GameSelection.selected_weather=="night")
	var sand:=preload("res://scripts/egypt_sand_effect.gd").new(); sand.car=car; add_child(sand)
	_add_driving_effects()
	_start_online_race()
	sector=Label.new(); sector.name="RaceSectorLabel"; sector.position=Vector2(28,218); sector.add_theme_font_size_override("font_size",18); sector.add_theme_color_override("font_shadow_color",Color.BLACK); sector.add_theme_constant_override("shadow_offset_x",2); sector.add_theme_constant_override("shadow_offset_y",2); hud.get_parent().add_child(sector); sector.hide()
	if GameSelection.selected_mode in ["ai", "spectator"]:
		var grid := preload("res://scripts/ai_grid.gd").new()
		grid.name = "AiGrid"
		grid.session = self
		grid.roster = GameSelection.identities()
		add_child(grid)

func _build_environment() -> void:
	preload("res://scripts/egypt_atmosphere.gd").setup(self,GameSelection.selected_weather=="night")

func _exit_tree() -> void:
	get_viewport().msaa_3d=previous_msaa; get_viewport().use_taa=previous_taa
	RenderingServer.directional_shadow_atlas_set_size(int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size",4096)),bool(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/16_bits",true)))
	RenderingServer.directional_soft_shadow_filter_set_quality(int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality",2)))

func _process(delta: float) -> void:
	super._process(delta)
	if is_instance_valid(assembly): assembly.cockpit_visible=cameras.cockpit_active
	# The dashboard display changes digits every frame. Avoid temporal history
	# on the cockpit so it stays readable; MSAA 4x still filters its geometry.
	if is_instance_valid(cameras):
		var temporal := GameSelection.graphics_quality > 0 and not cameras.cockpit_active
		if get_viewport().use_taa!=temporal: get_viewport().use_taa=temporal
	if is_instance_valid(car):
		var index: int = track.nearest_index(car.position); sector.text=track.sector_name(index); sector.modulate=track.sector_color(index)

