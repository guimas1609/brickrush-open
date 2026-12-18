extends "res://scripts/p16lego_model.gd"
const ORANGE=Color("ff5b08")
func moulded(parent: Node3D,piece_name: String,sections: Array,color: Color=RED) -> MeshInstance3D:
	var finish_color:=ORANGE if color==RED and piece_name in ["NoseTip","IntakeLip","MouldedEndplate"] else color
	return super.moulded(parent,piece_name,sections,finish_color)
func _ready() -> void:
	super._ready()
	var g:=Geometry.new()
	for side: float in [-1.,1.]:
		g.brick(Vector3(side*.968,.556,-.10),Vector3(.007,.073,.43),ORANGE)
		for i in range(7):
			g.brick(Vector3(side*(.83-i*.022),.75-i*.028,-.10+i*.11),Vector3(.065,.012,.102),ORANGE)
	g.finish(exterior,"OrangeTeamStripes",self)
	for side: float in [-1.,1.]:
		var sticker:=Label3D.new()
		sticker.name="TeamSticker"; sticker.text="19  /  C19 RACING"
		sticker.font_size=48; sticker.pixel_size=.0010; sticker.outline_size=0
		sticker.modulate=Color("f4f5eb"); sticker.position=Vector3(side*.975,.56,-.10)
		sticker.rotation.y=side*PI/2; sticker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		exterior.add_child(sticker)
	var number:=Label3D.new(); number.name="RaceNumberSticker"; number.text="19"
	number.font_size=80; number.pixel_size=.0013; number.modulate=Color("f4f5eb"); number.outline_size=0
	number.position=Vector3(0,.667,-1.02); number.rotation.x=-PI/2; exterior.add_child(number)
