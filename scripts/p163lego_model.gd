extends "res://scripts/p16lego_model.gd"

# The .3 retains its low nose, undercut pods, high airbox and gold accents.
# It shares only the brick builder, cockpit and running gear with P16 LEGO.
func halo_height() -> float: return 1.20

func _front_nose() -> void:
	var nose := Node3D.new(); nose.name="P163LegoLowNose"; exterior.add_child(nose)
	moulded(nose,"P163ContinuousNose",revised_sections("ContinuousNose",[[-3.00,.06,.31,.37,0],[-2.87,.13,.29,.40,0],[-2.53,.145,.30,.45,0],[-2.1,.165,.33,.50,0],[-1.65,.205,.35,.55,0],[-1.21,.28,.34,.61,0],[-.79,.38,.30,.665,0]]))
	for side: float in [-1.,1.]:
		connector_beam(nose,"P163NoseSpar",Vector3(side*.12,.29,-2.7),Vector3(side*.30,.35,-.88),BLACK)
		link(nose,Vector3(side*.065,.42,-2.75),Vector3(side*.23,.65,-.88),.009,GOLD)
	label(nose,"P16.3",Vector3(0,.55,-1.75),Vector3(-PI/2-.12,0,0),.0010)

func _sidepod(side: float) -> void:
	var pod := Node3D.new(); pod.name="TechnicSidepodLeft" if side<0 else "TechnicSidepodRight"; exterior.add_child(pod)
	var sections: Array=[[-.48,.235,.49,.76,side*.70],[-.22,.29,.39,.76,side*.70],[.15,.295,.34,.71,side*.70],[.54,.25,.31,.61,side*.66],[.90,.20,.29,.49,side*.55],[1.23,.145,.28,.40,side*.43],[1.48,.10,.28,.36,side*.34]]
	moulded(pod,"P163UndercutBricks",revised_sections("UndercutBody",sections))
	moulded(pod,"P163RecessedIntake",[[-.505,.19,.535,.681,side*.70],[-.49,.19,.535,.681,side*.70]],BLACK)
	moulded(pod,"P163IntakeBrow",[[-.525,.24,.715,.765,side*.70],[-.32,.265,.725,.784,side*.70]])
	connector_beam(pod,"P163ExposedUndercut",Vector3(side*.83,.31,-.48),Vector3(side*.55,.31,1.05),BLACK)
	for i in 6:
		var tile := box(pod,Vector3(side*(.72-i*.027),.775-i*.038,.03+i*.14),Vector3(.20,.018,.043),BLACK)
		tile.rotation.y=side*.22
	link(pod,Vector3(side*.99,.52,-.20),Vector3(side*.76,.39,.86),.012,GOLD)
	label(pod,"P16.3 LEGO",Vector3(side*1.017,.56,.05),Vector3(0,side*PI*.5,0),.00115)

func _engine_cover() -> void:
	moulded(exterior,"P163CokeBottleCover",revised_sections("CokeBottleEngineCover",[[.69,.29,.30,1.04,0],[.88,.28,.30,1.12,0],[1.12,.24,.29,1.0,0],[1.42,.19,.29,.85,0],[1.73,.145,.30,.70,0],[2.18,.075,.34,.54,0]]))
	moulded(exterior,"P163HighAirbox",[[.64,.145,.87,1.24,0],[.83,.17,.87,1.25,0],[1.03,.135,.81,1.10,0]])
	moulded(exterior,"P163AirboxOpening",[[.624,.094,1.0,1.177,0],[.64,.094,1.0,1.177,0]],BLACK)
	for i in 7:
		var z := 1.0+i*.145
		var height := 1.14-i*.066
		box(exterior,Vector3(0,height-.08,z),Vector3(.032,.16,.142),RED)
		box(exterior,Vector3(0,height+.004,z),Vector3(.036,.015,.14),GOLD)
