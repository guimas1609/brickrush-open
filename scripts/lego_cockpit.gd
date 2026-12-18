extends Node3D
const Geometry=preload("res://scripts/lego_geometry.gd")
const RED=Color("a80d20")
const SUIT=Color("c43339")
const DARK=Color("262b32")
const WHITE=Color("e4e7df")
const GLOVE=Color("414952")
var model: Node3D
var suit_color: Color=SUIT
var helmet_color: Color=WHITE
var visor_color: Color=Color("182831")
var skin_color: Color=Color("ecc137")
var forearms: Array[Node3D]=[]
var gear_label: Label3D
var speed_label: Label3D
var rpm_label: Label3D
var race_label: Label3D
var leds: Array[StandardMaterial3D]=[]
var input_bars: Array[MeshInstance3D]=[]
func _text(parent: Node3D,value: String,at: Vector3,pixel: float,color: Color=WHITE,font_size: int=32) -> Label3D:
	var text:=Label3D.new()
	text.text=value; text.position=at; text.pixel_size=pixel; text.font_size=font_size
	text.modulate=color; text.outline_size=0; text.no_depth_test=false
	text.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(text)
	return text
func _ready() -> void:
	name="HumanCockpit"
	# The mesh stays original and lightweight; identity provides the driver palette.
	suit_color=model.identity.pilot_suit
	helmet_color=model.identity.pilot_helmet
	visor_color=model.identity.pilot_visor
	skin_color=model.identity.pilot_skin
	var g:=Geometry.new()
	g.brick(Vector3(0,.265,-.04),Vector3(.69,.065,1.65),DARK)
	# Interlocking side walls, exposed top studs, belt slots and a moulded seat.
	for side: float in [-1.,1.]:
		for row in range(3):
			for i in range(10):
				var z: float=-.71+i*.15+(row%2)*.018
				g.brick(Vector3(side*.354,.34+row*.10,z),Vector3(.068,.096,.146),DARK)
		for i in range(10):
			g.stud(Vector3(side*.354,.598,-.71+i*.15),.023,.018,RED)
		g.brick(Vector3(side*.285,.43,.38),Vector3(.08,.27,.42),DARK)
		g.brick(Vector3(side*.12,.355,-.10),Vector3(.18,.14,.70),suit_color)
		for z: float in [-.40,-.22,-.04,.14]:
			g.brick(Vector3(side*.12,.43,z),Vector3(.17,.032,.174),suit_color)
		# Suit and shoulder harness; the torso stays visible in exterior views.
		g.brick(Vector3(side*.125,.57,.30),Vector3(.09,.21,.065),WHITE)
		g.brick(Vector3(side*.125,.51,.345),Vector3(.065,.045,.075),Color("646c73"))
	g.brick(Vector3(0,.51,.36),Vector3(.47,.32,.27),suit_color)
	g.brick(Vector3(0,.62,.51),Vector3(.50,.40,.075),DARK)
	g.brick(Vector3(0,.54,.20),Vector3(.065,.055,.022),Color("d6b449"))
	g.finish(self,"SeatBeltsAndCoaming",model)
	_build_eye_coaming()
	model.wheel=Node3D.new(); model.wheel.name="SteeringWheel"; model.wheel.position=Vector3(0,.68,-.38)
	add_child(model.wheel)
	_build_wheel()
	_build_console_details()
	for side: float in [-1.,1.]:
		var arm:=Node3D.new(); arm.name="LegoForearmLeft" if side<0 else "LegoForearmRight"; add_child(arm)
		var a:=Geometry.new()
		for i in range(6):
			a.brick(Vector3(0,0,(i+.5)/6.0),Vector3(.100,.090,.162),suit_color)
			a.brick(Vector3(side*.032,.047,(i+.5)/6.0),Vector3(.018,.010,.162),WHITE)
			a.stud(Vector3(-side*.022,.051,(i+.5)/6.0),.012,.007,suit_color)
		a.finish(arm,"SuitSleeveBricks",model)
		forearms.append(arm)
		var upper:=Geometry.new()
		upper.brick(Vector3(side*.27,.50,.30),Vector3(.13,.16,.23),suit_color)
		upper.stud(Vector3(side*.33,.47,.23),.059,.025,DARK,Vector3(side,0,0))
		upper.finish(self,"LegoShoulder",model)

func _build_console_details() -> void:
	var g := Geometry.new()
	for side: float in [-1.,1.]:
		g.brick(Vector3(side*.315,.478,-.04),Vector3(.10,.022,.46),Color("131b23"))
		for i in 3:
			g.stud(Vector3(side*.315,.499,-.19+i*.13),.021,.015,[Color("d0aa46"),Color("d83c37"),Color("398caa")][i])
		g.brick(Vector3(side*.215,.60,.28),Vector3(.04,.18,.035),Color("252b32"),Basis(Vector3.BACK,side*.13))
		g.brick(Vector3(side*.125,.57,.265),Vector3(.066,.23,.024),Color("b8a474"))
	g.brick(Vector3(0,.52,.245),Vector3(.075,.055,.030),Color("a7adb0"))
	g.stud(Vector3(0,.52,.267),.018,.012,Color("b22d30"),Vector3.BACK)
	g.finish(self,"ConsoleSwitchesAndHarnessBuckles",model)
	_text(self,"RADIO",Vector3(-.315,.514,-.03),.00024,WHITE,24).rotation.x=-PI*.5
	_text(self,"PIT",Vector3(.315,.514,-.03),.00024,WHITE,24).rotation.x=-PI*.5
func _build_eye_coaming() -> void:
	# A slimmer eye-view shell keeps the approved exterior shape in every
	# outside camera. Each player receives a separate visibility layer.
	var shell:=Node3D.new(); shell.name="EyeCockpitShell"; add_child(shell)
	var g:=Geometry.new()
	for side: float in [-1.,1.]:
		for row in range(4):
			for i in range(12):
				g.brick(Vector3(side*.435,.405+row*.078,-.76+i*.12),Vector3(.045,.075,.117),RED)
		for i in range(12):
			g.brick(Vector3(side*.435,.687,-.76+i*.12),Vector3(.060,.028,.117),RED)
			g.stud(Vector3(side*.435,.709,-.76+i*.12),.017,.009,RED)
		# The sidepod shoulder sits below the narrow cockpit rim.
		for i in range(10):
			g.brick(Vector3(side*.68,.425,-.64+i*.12),Vector3(.40,.040,.117),RED)
			g.stud(Vector3(side*.61,.452,-.64+i*.12),.017,.009,RED)
	for mesh in g.finish(shell,"ThinCockpitSidewall",model): mesh.layers=1<<21
func _build_wheel() -> void:
	var wheel: Node3D=model.wheel
	var g:=Geometry.new()
	# Wider LEGO dashboard frame: the screen reads as an actual module rather
	# than text floating on the steering wheel.
	g.brick(Vector3(0,.088,.010),Vector3(.385,.245,.070),Color("11151b"))
	g.brick(Vector3(0,.086,.048),Vector3(.337,.194,.012),Color("061018"))
	for side: float in [-1.,1.]:
		g.brick(Vector3(side*.188,.088,.052),Vector3(.030,.230,.020),Color("313940"))
		g.stud(Vector3(side*.145,.170,.062),.018,.015,Color("efb92f"),Vector3.BACK)
		g.stud(Vector3(side*.145,-.005,.062),.018,.015,Color("d3353e"),Vector3.BACK)
	g.brick(Vector3(0,-.02,0),Vector3(.49,.315,.06),DARK)
	g.brick(Vector3(0,.075,.035),Vector3(.30,.175,.022),Color("061018"))
	for side: float in [-1.,1.]:
		g.brick(Vector3(side*.253,-.02,.025),Vector3(.058,.255,.075),DARK)
		g.brick(Vector3(side*.19,-.025,-.05),Vector3(.044,.17,.018),Color("606871"))
		for i in range(4):
			var c: Color=[Color("e6bd27"),Color("c82828"),Color("267eaf"),Color("48a86d")][i]
			g.stud(Vector3(side*.194,.10-i*.061,.043),.015,.018,c,Vector3.BACK)
		g.stud(Vector3(side*.105,-.115,.047),.026,.025,Color("267eaf") if side>0 else Color("e6bd27"),Vector3.BACK)
	g.stud(Vector3(0,-.115,.047),.026,.023,Color("d6b449"),Vector3.BACK)
	g.finish(wheel,"WheelButtonsAndPaddles",model)
	var data:=Node3D.new(); data.name="LiveTelemetry"; wheel.add_child(data)
	gear_label=_text(data,"1",Vector3(-.092,.077,.070),.00105,WHITE,72)
	speed_label=_text(data,"000",Vector3(.060,.075,.070),.00085,WHITE,40)
	rpm_label=_text(data,"3500 RPM",Vector3(.057,.145,.070),.00053,Color("80bdb9"),26)
	_text(data,"KM/H",Vector3(.060,.036,.070),.00040,Color("80bdb9"),24)
	# Thin painted dividers and data labels read as a racing display. Shift
	# lamps sit above the bezel, rather than being hidden behind its face.
	model.box(wheel,Vector3(-.025,.095,.069),Vector3(.002,.14,.002),Color("3a626e"))
	_text(data,"GEAR",Vector3(-.092,.029,.070),.00036,Color("6eaeae"),22)
	_text(data,"C19" if model.identity.prototype_name.begins_with("C19") else "P16",Vector3(0,-.034,.066),.00055,Color("65cfb7"),24)
	race_label=_text(data,"LAP 0/3 · P1",Vector3(0,-.076,.066),.00040,Color("b9d9e6"),20)
	for i in range(2):
		var color:=Color("4cd9ae") if i==0 else Color("eb664b")
		var background: MeshInstance3D=model.box(wheel,Vector3(0,.021-i*.018,.050),Vector3(.24,.009,.002),Color("1c3039"))
		var bar: MeshInstance3D=model.box(wheel,Vector3(0,.021-i*.018,.053),Vector3(1,.007,.002),color)
		var finish:=StandardMaterial3D.new(); finish.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; finish.albedo_color=color
		bar.material_override=finish; input_bars.append(bar)
	_text(data,"N",Vector3(-.194,.10,.058),.00036,DARK,24)
	_text(data,"P",Vector3(.194,.10,.058),.00036,WHITE,24)
	for i in range(12):
		var led: MeshInstance3D=model.box(wheel,Vector3((i-5.5)*.023,.224,.074),Vector3(.015,.012,.008),Color("17262a"))
		var finish:=StandardMaterial3D.new(); finish.albedo_color=Color("17262a"); finish.emission_enabled=true
		finish.emission=Color.BLACK; finish.emission_energy_multiplier=1.2; finish.roughness=.4
		led.material_override=finish; leds.append(finish)
	model.hands=Node3D.new(); model.hands.name="LegoGlovedHands"; wheel.add_child(model.hands)
	var h:=Geometry.new()
	for side: float in [-1.,1.]:
		# Squared C-shaped grips, built from short bricks around the wheel handles.
		for i in range(7):
			var angle: float=lerpf(-.4,PI+.4,i/6.0)
			var center:=Vector3(side*(.253+cos(angle)*.047),-.025,.026+sin(angle)*.047)
			h.brick(center,Vector3(.027,.078,.027),GLOVE,Basis(Vector3.UP,-side*angle))
		h.brick(Vector3(side*.280,-.025,.100),Vector3(.085,.095,.043),GLOVE)
		h.brick(Vector3(side*.286,-.018,.126),Vector3(.067,.066,.010),WHITE)
		for finger in range(3):
			h.brick(Vector3(side*.266,.018-finger*.028,.139),Vector3(.066,.023,.014),WHITE)
		h.brick(Vector3(side*.225,-.058,.101),Vector3(.032,.047,.041),WHITE,Basis(Vector3.BACK,side*.35))
		h.brick(Vector3(side*.265,-.090,.118),Vector3(.085,.060,.057),suit_color)
		h.brick(Vector3(side*.265,-.073,.150),Vector3(.063,.022,.009),WHITE)
	h.finish(model.hands,"LegoGloveClamps",model)
func build_helmet() -> void:
	var head:=Node3D.new(); head.name="ExternalHelmet"; head.position=Vector3(0,.86,.25); model.add_child(head)
	var g:=Geometry.new()
	# A small stacked head, helmet crown and visor make the driver read as a
	# minifigure at racing distance without importing a commercial mesh.
	g.stud(Vector3(0,-.025,0),.125,.22,skin_color)
	g.stud(Vector3(0,.005,.009),.166,.24,helmet_color)
	g.stud(Vector3(0,.134,.009),.127,.022,helmet_color)
	g.brick(Vector3(0,.015,-.154),Vector3(.245,.088,.025),visor_color)
	g.brick(Vector3(0,-.067,-.122),Vector3(.25,.06,.09),helmet_color)
	g.brick(Vector3(0,.137,-.015),Vector3(.042,.018,.21),suit_color)
	for side: float in [-1.,1.]:
		g.stud(Vector3(side*.165,.01,.005),.029,.018,suit_color,Vector3(side,0,0))
	if model.identity.garage_helmet_style == 1:
		for side: float in [-1.0, 1.0]:
			g.brick(Vector3(side*.13,.22,0),Vector3(.075,.20,.075),helmet_color, Basis(Vector3.FORWARD, side*.35))
	elif model.identity.garage_helmet_style == 2:
		g.brick(Vector3(0,.20,0),Vector3(.10,.12,.22),Color("f43983"))
		for z in [-.08, 0.0, .08]: g.brick(Vector3(0,.27,z),Vector3(.08,.06,.055),Color("ffdf45"))
	elif model.identity.garage_helmet_style == 3:
		g.brick(Vector3(0,.20,0),Vector3(.12,.08,.16),helmet_color)
		g.brick(Vector3(0,.25,-.07),Vector3(.10,.09,.24),Color("48c8eb"))
		g.stud(Vector3(0,.25,-.20),.055,.03,Color("ff9c2b"),Vector3.FORWARD)
	elif model.identity.garage_helmet_style == 4:
		g.brick(Vector3(0,.22,.02),Vector3(.18,.13,.18),helmet_color)
		g.brick(Vector3(0,.29,-.07),Vector3(.16,.13,.12),helmet_color)
		for side: float in [-1.0, 1.0]:
			g.brick(Vector3(side*.06,.37,-.07),Vector3(.045,.07,.05),helmet_color)
			g.brick(Vector3(side*.035,.30,-.135),Vector3(.02,.025,.01),Color("15171b"))
		g.brick(Vector3(.12,.23,.12),Vector3(.13,.035,.035),helmet_color,Basis(Vector3.UP,.5))
	elif model.identity.garage_helmet_style == 5:
		g.stud(Vector3(0,.23,0),.11,.16,helmet_color)
		g.stud(Vector3(0,.315,0),.085,.01,Color("593522"))
		g.brick(Vector3(.13,.24,0),Vector3(.04,.10,.04),helmet_color)
		g.brick(Vector3(.11,.29,0),Vector3(.07,.03,.04),helmet_color)
		g.brick(Vector3(.11,.19,0),Vector3(.07,.03,.04),helmet_color)
	g.finish(head,"MinifigureHelmetAndVisor",model)
func update_driver(car: RacingCar,cockpit: bool) -> void:
	model.set_meta("cockpit_active",cockpit)
	model.get_node("ExternalHelmet").visible=true
	model.hands.visible=true
	for i in range(forearms.size()):
		var side: float=-1 if i==0 else 1
		var elbow:=Vector3(side*.32,.435,.265)
		var wrist: Vector3=model.wheel.transform*Vector3(side*.265,-.079,.13)
		var direction: Vector3=wrist-elbow
		forearms[i].transform=Transform3D(Basis.looking_at(-direction.normalized(),Vector3.UP).scaled_local(Vector3(1,1,direction.length())),elbow)
	gear_label.text="R" if car.reversing else str(car.gear)
	speed_label.text="%03d" % int(car.linear_velocity.length()*3.6)
	rpm_label.text="%04d RPM" % int(car.engine_rpm)
	var lap: int = int(car.get_meta("race_lap",0))
	var total: int = int(car.get_meta("race_total_laps",3))
	var position: int = int(car.get_meta("race_position",1))
	race_label.text="LAP %d/%d · P%d" % [mini(lap+1,total),total,position]
	for i in range(input_bars.size()):
		var value: float=clampf(car.driver.throttle if i==0 else car.driver.brake,0,1)
		input_bars[i].visible=value>.001
		input_bars[i].scale.x=maxf(value*.24,.001)
		input_bars[i].position.x=-.12+value*.12
	var fraction:=clampf((car.engine_rpm-car.config.idle_rpm)/maxf(car.config.redline_rpm-car.config.idle_rpm,1),0,1)
	for i in range(leds.size()):
		var color:=Color("4cd46d") if i<4 else (Color("f4cc39") if i<8 else Color("f24839"))
		var active: bool=i<2 or fraction>(i+1)/13.0
		leds[i].emission=color*(.35 if i<2 and fraction<.1 else 1.) if active else Color.BLACK
		leds[i].albedo_color=color if active else Color("17262a")

