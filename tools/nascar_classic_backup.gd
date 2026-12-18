extends Node3D
const Geometry=preload("res://scripts/lego_geometry.gd")
var identity: Resource
var g=Geometry.new()
func mat(c: Color) -> StandardMaterial3D:
 var m:=StandardMaterial3D.new(); m.albedo_color=c; m.roughness=.3; return m
func tile(at: Vector3, size: Vector3, color: Color, rotation: Vector3=Vector3.ZERO) -> void:
 g.brick(at,size,color,Basis.from_euler(rotation))
func text(value: String, at: Vector3, rotation: Vector3, size: float, color: Color) -> void:
 var n:=Label3D.new(); n.text=value; n.position=at; n.rotation=rotation; n.font_size=128; n.pixel_size=size; n.outline_size=10; n.outline_modulate=Color("10141b"); n.modulate=color; add_child(n)
func polygon(points: Array, color: Color, normal: Vector3) -> void:
 var tool:=SurfaceTool.new(); tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 Geometry._polygon(tool,points,normal.normalized())
 var node:=MeshInstance3D.new(); node.mesh=tool.commit(); node.material_override=mat(color); node.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED; add_child(node)
func beam(a: Vector3,b: Vector3,width: float,color: Color) -> void:
 g.brick((a+b)*.5,Vector3(width,a.distance_to(b),width),color,Basis(Quaternion(Vector3.UP,(b-a).normalized())))
func _ready() -> void:
 var c: Color=identity.primary
 var a: Color=identity.accent
 var black:=Color("15191e")
 var glass:=Color("233d4b")
 # Continuous body panels with real wheel cut-outs.
 for side in [-1.,1.]:
  for i in range(86):
   var z: float=-2.13+(i+.5)*.05
   var low: float=-.08
   for axle in [-1.45,1.35]:
    var distance: float=absf(z-axle)
    if distance<.425: low=maxf(low,.12+sqrt(.425*.425-distance*distance))
   var high: float=.62 if absf(z)<1.9 else .53
   if high>low: tile(Vector3(side*.91,(low+high)/2,z),Vector3(.18,high-low,.049),c)
  tile(Vector3(side*.91,-.045,.0),Vector3(.18,.08,1.82),a)
  # One door panel and a narrow shoulder, rather than disconnected blocks.
  tile(Vector3(side*.94,.3,.0),Vector3(.13,.55,1.65),c)
  tile(Vector3(side*.84,.6,.0),Vector3(.19,.09,1.7),c)
  # Trapezoid side windows with inset glazing.
  polygon([Vector3(side*.855,.65,-.77),Vector3(side*.67,1.12,-.29),Vector3(side*.67,1.12,.57),Vector3(side*.855,.65,1.08)],glass,Vector3(side,0,0))
  beam(Vector3(side*.86,.63,-.8),Vector3(side*.67,1.14,-.31),.075,c)
  beam(Vector3(side*.86,.63,1.1),Vector3(side*.67,1.14,.59),.09,c)
  beam(Vector3(side*.855,.64,.34),Vector3(side*.67,1.13,.3),.065,c)
  if side<0:
   for z in [-.48,-.28,-.08,.12]: beam(Vector3(-.865,.67,z),Vector3(-.7,1.04,z+.08),.012,black)
   for t in [.25,.5,.75]: beam(Vector3(lerpf(-.855,-.67,t),lerpf(.65,1.12,t),lerpf(-.72,-.29,t)),Vector3(lerpf(-.855,-.67,t),lerpf(.65,1.12,t),.29),.012,black)
  text(identity.prototype_name.get_slice(" ",1),Vector3(side*1.012,.32,.0),Vector3(0,side*PI/2,0),.0036,a)
  text("BRICK OIL",Vector3(side*1.013,.34,.72),Vector3(0,side*PI/2,0),.00065,Color.WHITE)
  text("RACE / 1987",Vector3(side*1.013,.29,-.78),Vector3(0,side*PI/2,0),.00045,a)
 # Solid sculpted hood and rear deck, with subtle panel joints.
 for x in [-.405,.405]: tile(Vector3(x,.565,-1.48),Vector3(.804,.12,1.28),c)
 tile(Vector3(0,.61,-.85),Vector3(1.66,.08,.12),c)
 tile(Vector3(0,.575,1.55),Vector3(1.68,.12,.99),c)
 polygon([Vector3(-.83,.65,-.79),Vector3(.83,.65,-.79),Vector3(.65,1.12,-.31),Vector3(-.65,1.12,-.31)],glass,Vector3(0,1,-1))
 polygon([Vector3(-.83,.65,1.09),Vector3(-.65,1.12,.59),Vector3(.65,1.12,.59),Vector3(.83,.65,1.09)],glass,Vector3(0,1,1))
 for x in [-.345,.345]: tile(Vector3(x,1.15,.14),Vector3(.684,.085,.99),c)
 tile(Vector3(0,1.135,-.37),Vector3(1.39,.09,.13),c)
 tile(Vector3(0,1.135,.65),Vector3(1.39,.09,.13),c)
 tile(Vector3(0,.47,-2.085),Vector3(1.82,.2,.16),c)
 for side in [-1.,1.]:
  tile(Vector3(side*.9,.6,-1.45),Vector3(.2,.09,.85),c)
  tile(Vector3(side*.9,.6,1.35),Vector3(.2,.09,.85),c)
 # Classic grille, lamp decals, bumper and splitter.
 tile(Vector3(0,.25,-2.09),Vector3(1.78,.28,.12),c)
 tile(Vector3(0,.28,-2.16),Vector3(.95,.15,.025),black)
 for x in [-.38,-.19,0,.19,.38]: tile(Vector3(x,.28,-2.18),Vector3(.018,.13,.015),Color("71777b"))
 for x in [-.68,.68]:
  tile(Vector3(x,.29,-2.16),Vector3(.35,.16,.025),Color("ece2c1"))
  tile(Vector3(x,.3,2.025),Vector3(.32,.12,.04),Color("b42626"))
 tile(Vector3(0,.055,-2.15),Vector3(1.96,.1,.15),a)
 tile(Vector3(0,.23,2),Vector3(1.8,.34,.1),c)
 tile(Vector3(0,.73,1.98),Vector3(1.84,.24,.055),a,Vector3(-.18,0,0))
 text(identity.prototype_name.get_slice(" ",1),Vector3(0,1.197,.14),Vector3(-PI/2,0,0),.004,a)
 text("BRICK OIL",Vector3(0,.628,-1.42),Vector3(-PI/2,0,0),.0015,Color.WHITE)
 for side in [-1.,1.]:
  for z in [-1.93,-.81,1.13,1.73]: g.stud(Vector3(side*.66,.639,z),.023,.012,Color("92959a"))
 for x in [-.57,.57]:
  for z in [-.08,.47]: g.stud(Vector3(x,1.199,z),.055,.025,c)
 g.finish(self,"StockCarPanels",self)
 for i in range(4):
  var w:=Node3D.new(); w.name=("FrontWheel" if i<2 else "RearWheel")+str(i); w.position=Vector3(-.87 if i%2==0 else .87,.12,-1.45 if i<2 else 1.35); add_child(w)
  for data in [[.34,.36,black],[.205,.375,Color("34383c")],[.065,.39,Color("94999f")]]:
   var t:=MeshInstance3D.new(); var m:=CylinderMesh.new(); m.top_radius=data[0]; m.bottom_radius=data[0]; m.height=data[1]; m.radial_segments=32; t.mesh=m; t.rotation.z=PI/2; t.material_override=mat(data[2]); w.add_child(t)
  for side in [-1.,1.]:
   for j in range(5):
    var angle:=TAU*j/5; var bolt:=MeshInstance3D.new(); var bm:=SphereMesh.new(); bm.radius=.018; bm.height=.036; bolt.mesh=bm; bolt.material_override=mat(Color("bbc0c4")); bolt.position=Vector3(side*.2,cos(angle)*.12,sin(angle)*.12); w.add_child(bolt)
