extends Node3D

var track: RacingTrack
var quality_scale:=1.0
var banks: Array[GPUParticles3D]=[]
const BANK_FRACTIONS: Array[float]=[.045,.19,.37,.58,.76]

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_PAUSABLE
	if not is_instance_valid(track) or DisplayServer.get_name()=="headless": return
	var radial:=GradientTexture2D.new()
	radial.width=64; radial.height=64
	radial.fill=GradientTexture2D.FILL_RADIAL
	radial.fill_from=Vector2(.5,.5); radial.fill_to=Vector2(1,.5)
	var fade:=Gradient.new()
	fade.set_color(0,Color(.68,.74,.78,.34)); fade.set_color(1,Color(.68,.74,.78,0))
	radial.gradient=fade
	var material:=StandardMaterial3D.new()
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	material.vertex_color_use_as_albedo=true
	material.albedo_color=Color(.70,.76,.80,.52)
	material.albedo_texture=radial
	for fraction: float in BANK_FRACTIONS:
		var index:=clampi(int(track.points.size()*fraction),0,track.points.size()-1)
		var frame: Transform3D=track.road_transform(index)
		var bank:=GPUParticles3D.new()
		bank.name="RainFogBank"
		bank.amount=int(38*quality_scale)
		bank.lifetime=7.5
		bank.local_coords=true
		bank.fixed_fps=20
		bank.interpolate=true
		bank.visibility_aabb=AABB(Vector3(-13,-1,-18),Vector3(26,5,36))
		bank.position=frame.origin+Vector3.UP*.25
		var process:=ParticleProcessMaterial.new()
		process.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
		process.emission_box_extents=Vector3(8.0,.40,11.0)
		process.direction=Vector3(.12,.04,.07)
		process.spread=32.0
		process.gravity=Vector3.ZERO
		process.initial_velocity_min=.08; process.initial_velocity_max=.22
		process.scale_min=.70; process.scale_max=1.35
		process.lifetime_randomness=.35
		var ramp:=Gradient.new()
		ramp.offsets=PackedFloat32Array([0,.12,.72,1])
		ramp.colors=PackedColorArray([Color(1,1,1,0),Color(1,1,1,.50),Color(1,1,1,.34),Color(1,1,1,0)])
		var ramp_texture:=GradientTexture1D.new(); ramp_texture.gradient=ramp
		process.color_ramp=ramp_texture
		bank.process_material=process
		var quad:=QuadMesh.new(); quad.size=Vector2(5.2,2.1); quad.material=material
		bank.draw_pass_1=quad
		add_child(bank); banks.append(bank)
