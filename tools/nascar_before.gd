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
func _ready() -> void:
 var c: Color=identity.primary
 var a: Color=identity.accent
 var black:=Color("15191e")
 var glass:=Color("233d4b")
 # Individual chamfered panels follow the stock-car silhouette and leave wheel openings.
 tile(Vector3(0,.03,0),Vector3(1.62,.14,3.95),black)
 for side in [-1.,1.]:
  for z in [-1.96,-.65,-.23,.2,.63,1.91]:
   tile(Vector3(side*.91,.2,z),Vector3(.24,.35,.38),c)
  for axle in [-1.45,1.35]:
   for i in range(9):
    var angle:=PI*float(i)/8
    var z: float=axle+cos(angle)*.46
    var y: float=.12+sin(angle)*.46
    tile(Vector3(side*.93,y,z),Vector3(.22,.12,.22),c,Vector3(-angle+PI/2,0,0))
  tile(Vector3(side*.91,.05,.05),Vector3(.18,.12,1.7),a)
  # Door top and beltline.
  tile(Vector3(side*.87,.46,.1),Vector3(.14,.14,1.61),c)
  tile(Vector3(side*.77,.75,.18),Vector3(.07,.49,.08),c)
  for z in [-.59,.89]:
   tile(Vector3(side*.74,.74,z),Vector3(.08,.55,.09),c,Vector3(-.48 if z<0 else .48,0,0))
  # Side glass and window net on driver's side.
  tile(Vector3(side*.765,.73,.12),Vector3(.025,.39,1.13),glass)
  if side<0:
   for z in [-.33,-.12,.09,.3,.51]: tile(Vector3(side*.785,.73,z),Vector3(.014,.4,.015),black)
   for y in [.6,.73,.86]: tile(Vector3(side*.787,y,.12),Vector3(.014,.016,1.1),black)
  text(identity.prototype_name.get_slice(" ",1),Vector3(side*1.045,.29,.06),Vector3(0,side*PI/2,0),.0038,a)
  text("BRICK OIL",Vector3(side*1.047,.26,.83),Vector3(0,side*PI/2,0),.00065,Color.WHITE)
 # Long segmented hood and rear deck.
 for z in [-1.88,-1.62,-1.36,-1.1,-.84]:
  for x in [-.61,-.205,.205,.61]: tile(Vector3(x,.48,z),Vector3(.4,.13,.25),c)
 for z in [1.15,1.42,1.69]: tile(Vector3(0,.47,z),Vector3(1.67,.14,.26),c)
 tile(Vector3(0,.73,-.65),Vector3(1.4,.035,.67),glass,Vector3(-.65,0,0))
 tile(Vector3(0,.73,.91),Vector3(1.38,.035,.6),glass,Vector3(.68,0,0))
 for x in [-.57,-.19,.19,.57]:
  for z in [-.12,.2,.52]: tile(Vector3(x,1.015,z),Vector3(.375,.1,.31),c)
 tile(Vector3(0,.99,-.33),Vector3(1.48,.1,.13),c)
 tile(Vector3(0,.99,.7),Vector3(1.48,.1,.13),c)
 # Classic grille, lamp decals, bumper and splitter.
 tile(Vector3(0,.25,-2.09),Vector3(1.78,.28,.12),c)
 tile(Vector3(0,.28,-2.16),Vector3(.95,.15,.025),black)
 for x in [-.38,-.19,0,.19,.38]: tile(Vector3(x,.28,-2.18),Vector3(.018,.13,.015),Color("71777b"))
 for x in [-.68,.68]:
  tile(Vector3(x,.29,-2.16),Vector3(.35,.16,.025),Color("ece2c1"))
  tile(Vector3(x,.3,2.025),Vector3(.32,.12,.04),Color("b42626"))
 tile(Vector3(0,.055,-2.15),Vector3(1.96,.1,.15),a)
 tile(Vector3(0,.23,2),Vector3(1.8,.34,.1),c)
 tile(Vector3(0,.58,1.91),Vector3(1.84,.24,.055),a,Vector3(-.18,0,0))
 text(identity.prototype_name.get_slice(" ",1),Vector3(0,1.073,.2),Vector3(-PI/2,0,0),.004,a)
 text("BRICK OIL",Vector3(0,.552,-1.35),Vector3(-PI/2,0,0),.0015,Color.WHITE)
 for side in [-1.,1.]:
  for z in [-1.93,-.81,1.13,1.73]: g.stud(Vector3(side*.66,.556,z),.023,.012,Color("92959a"))
 for x in [-.57,.57]:
  for z in [-.08,.47]: g.stud(Vector3(x,1.074,z),.055,.025,c)
 g.finish(self,"StockCarPanels",self)
 for i in range(4):
  var w:=Node3D.new(); w.name=("FrontWheel" if i<2 else "RearWheel")+str(i); w.position=Vector3(-.87 if i%2==0 else .87,.12,-1.45 if i<2 else 1.35); add_child(w)
  for data in [[.34,.36,black],[.205,.375,Color("34383c")],[.065,.39,Color("94999f")]]:
   var t:=MeshInstance3D.new(); var m:=CylinderMesh.new(); m.top_radius=data[0]; m.bottom_radius=data[0]; m.height=data[1]; m.radial_segments=32; t.mesh=m; t.rotation.z=PI/2; t.material_override=mat(data[2]); w.add_child(t)
  for side in [-1.,1.]:
   for j in range(5):
    var angle:=TAU*j/5; var bolt:=MeshInstance3D.new(); var bm:=SphereMesh.new(); bm.radius=.018; bm.height=.036; bolt.mesh=bm; bolt.material_override=mat(Color("bbc0c4")); bolt.position=Vector3(side*.2,cos(angle)*.12,sin(angle)*.12); w.add_child(bolt)
