extends Node3D
const Geometry=preload("res://scripts/lego_geometry.gd")
var identity: Resource
var g=Geometry.new()
const LENGTH_FACTOR := 0.86
var number: String
func mat(c: Color) -> StandardMaterial3D:
 var m:=StandardMaterial3D.new(); m.albedo_color=c; m.roughness=.32; return m
func tile(at: Vector3,size: Vector3,color: Color,rot: Vector3=Vector3.ZERO) -> void:
 g.brick(at,size,color,Basis.from_euler(rot))
func beam(a: Vector3,b: Vector3,width: float,color: Color) -> void:
 g.brick((a+b)*.5,Vector3(width,a.distance_to(b),width),color,Basis(Quaternion(Vector3.UP,(b-a).normalized())))
func mesh_node(parent: Node3D,mesh: Mesh,at: Vector3,color: Color,rot: Vector3=Vector3.ZERO) -> MeshInstance3D:
 var n:=MeshInstance3D.new(); n.mesh=mesh; n.position=at; n.rotation=rot; n.material_override=mat(color); parent.add_child(n); return n
func cylinder(parent: Node3D,at: Vector3,radius: float,height: float,color: Color,axis: Vector3=Vector3.UP) -> void:
 var m:=CylinderMesh.new(); m.top_radius=radius; m.bottom_radius=radius; m.height=height; m.radial_segments=24
 var n:=mesh_node(parent,m,at,color); n.quaternion=Quaternion(Vector3.UP,axis)
func text(value: String,at: Vector3,rot: Vector3,size: float,color: Color) -> void:
 var n:=Label3D.new(); n.text=value; n.position=at; n.rotation=rot; n.font_size=128; n.pixel_size=size; n.outline_size=14; n.outline_modulate=Color("111923"); n.modulate=color; add_child(n)
func polygon(points: Array,color: Color,normal: Vector3) -> void:
 var t:=SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); Geometry._polygon(t,points,normal.normalized())
 var n:=mesh_node(self,t.commit(),Vector3.ZERO,color); n.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
func _ready() -> void:
 number="75" if identity.prototype_name.contains("27") else identity.prototype_name.get_slice(" ",1)
 var white:=Color("eceee9")
 var black:=Color("15191e")
 var blue:=Color("087cba")
 var red:=Color("df2631")
 if number=="46": blue=Color("123a99"); red=Color("edac18")
 if number=="88": white=Color("333840"); blue=Color("b78c32"); red=Color("cf3430")
 # Technic chassis and side skirt.
 tile(Vector3(0,-.08,0),Vector3(1.7,.16,4.22),black)
 for side in [-1.,1.]:
  tile(Vector3(side*.92,.04,0),Vector3(.17,.15,1.85),black)
  tile(Vector3(side*.91,.26,.03),Vector3(.18,.4,1.85),blue)
  tile(Vector3(side*.88,.49,.0),Vector3(.23,.19,1.86),white)
  tile(Vector3(side*.9,.22,1.91),Vector3(.2,.5,.46),blue)
  tile(Vector3(side*.9,.22,-2.02),Vector3(.2,.5,.33),white)
  # Smooth moulded fender surfaces; a true semicircular opening with a rolled lip.
  for axle in [-1.45,1.35]:
   var tool:=SurfaceTool.new(); tool.begin(Mesh.PRIMITIVE_TRIANGLES)
   for j in range(32):
    var t0:=PI*j/32; var t1:=PI*(j+1)/32
    var p0:=Vector3(side*1.015,.12+sin(t0)*.405,axle+cos(t0)*.445)
    var p1:=Vector3(side*1.015,.12+sin(t1)*.405,axle+cos(t1)*.445)
    var q0:=Vector3(side*.92,.12+sin(t0)*.565,axle+cos(t0)*.60)
    var q1:=Vector3(side*.92,.12+sin(t1)*.565,axle+cos(t1)*.60)
    Geometry._polygon(tool,[p0,p1,q1,q0],Vector3(side,.2,0))
    Geometry._polygon(tool,[q0,q1,Vector3(side*.70,q1.y,q1.z),Vector3(side*.70,q0.y,q0.z)],Vector3(0,1,0))
   var n:=mesh_node(self,tool.commit(),Vector3.ZERO,white if axle<0 else blue); n.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
   for off in [-.49,.49]: cylinder(self,Vector3(side*.96,.48,axle+off),.046,.035,black,Vector3(side,0,0)); cylinder(self,Vector3(side*.982,.48,axle+off),.023,.04,blue,Vector3(side,0,0))
  # Printed angular racing graphics, inset to body face.
  var x: float=side*1.005
  polygon([Vector3(x,.13,-.87),Vector3(x,.44,.10),Vector3(x,.37,.85),Vector3(x,.11,.85)],red,Vector3(side,0,0))
  polygon([Vector3(x+side*.002,.17,-.86),Vector3(x+side*.002,.37,.16),Vector3(x+side*.002,.3,-.16)],white,Vector3(side,0,0))
  text(number,Vector3(side*1.012,.31,.03),Vector3(0,side*PI/2,0),.0035,white)
  text("BRICK / MOTORSPORT",Vector3(side*1.014,.12,.68),Vector3(0,side*PI/2,0),.00038,white)
  text("OIL",Vector3(side*1.014,.4,.77),Vector3(0,side*PI/2,0),.0006,white)
  for z in [-.78,.78]:
   cylinder(self,Vector3(side*.99,.48,z),.052,.035,black,Vector3(side,0,0))
   cylinder(self,Vector3(side*1.014,.48,z),.026,.036,Color("80858c"),Vector3(side,0,0))
  # Open windows and visible cage, as on the supplied Technic reference.
  beam(Vector3(side*.81,.59,-.78),Vector3(side*.63,1.01,-.25),.075,black)
  beam(Vector3(side*.81,.59,.99),Vector3(side*.63,1.01,.53),.09,black)
  beam(Vector3(side*.64,1.03,-.27),Vector3(side*.64,1.03,.57),.09,black)
  beam(Vector3(side*.8,.59,.45),Vector3(side*.64,1.01,.32),.065,white)
  # Seats and cabin interior.
  tile(Vector3(side*.35,.42,.35),Vector3(.42,.16,.52),red)
  tile(Vector3(side*.35,.67,.59),Vector3(.42,.5,.1),red,Vector3(.12,0,0))
  for z in [-.24,.01,.26,.51]: g.stud(Vector3(side*.65,1.04,z),.034,.012,Color("434a53"))
 # Smooth white hood borders with black exposed engine louvers.
 for side in [-1.,1.]:
  tile(Vector3(side*.61,.55,-1.44),Vector3(.36,.16,1.29),white,Vector3(0,0,side*.06))
  tile(Vector3(side*.29,.55,-1.43),Vector3(.2,.1,1.13),black)
 for z in [-1.86,-1.59,-1.32,-1.05]:
  tile(Vector3(0,.59,z),Vector3(.85,.06,.17),black,Vector3(.12,0,0))
  for side in [-1.,1.]: g.stud(Vector3(side*.31,.63,z),.027,.015,Color("697078"))
 tile(Vector3(0,.54,-2.02),Vector3(1.68,.15,.22),white)
 tile(Vector3(0,.59,-.79),Vector3(1.55,.08,.12),black)
 # Layered nose lamps and grille mesh.
 for side in [-1.,1.]:
  tile(Vector3(side*.61,.385,-2.185),Vector3(.43,.1,.035),Color("586873"))
  tile(Vector3(side*.61,.407,-2.209),Vector3(.33,.023,.015),Color("d9e8e9"))
 for x in [-.4,-.3,-.2,-.1,0.,.1,.2,.3,.4]:
  tile(Vector3(x,.24,-2.174),Vector3(.012,.17,.015),Color("50555a"))
 for side in [-1.,1.]:
  for z in [-1.71,-1.16]:
   cylinder(self,Vector3(side*.29,.639,z),.042,.018,black)
  text("TECH / RACING",Vector3(side*.68,.647,-1.43),Vector3(-PI/2,0,0),.00038,black)
 # Low dark roof with printed number and visible structural ribs.
 for x in [-.32,.32]: tile(Vector3(x,1.035,.15),Vector3(.63,.055,.85),black)
 for z in [-.28,.58]: tile(Vector3(0,1.03,z),Vector3(1.35,.07,.09),black)
 text(number,Vector3(0,1.067,.13),Vector3(-PI/2,0,0),.004,white)
 # Rear deck and racing spoiler.
 tile(Vector3(0,.53,1.54),Vector3(1.54,.16,1.03),blue)
 for side in [-1.,1.]: beam(Vector3(side*.57,.57,1.87),Vector3(side*.57,.7,2.01),.08,black)
 tile(Vector3(0,.72,2.01),Vector3(1.92,.09,.2),black,Vector3(-.12,0,0))
 # Modern recessed grille, tapered headlamps and splitter.
 tile(Vector3(0,.3,-2.1),Vector3(1.77,.32,.13),black)
 tile(Vector3(0,.46,-2.14),Vector3(1.73,.1,.11),white)
 tile(Vector3(0,.06,-2.17),Vector3(1.99,.07,.28),black)
 for side in [-1.,1.]:
  tile(Vector3(side*.86,.24,-2.16),Vector3(.18,.38,.15),red if side<0 else blue)
  polygon([Vector3(side*.81,.4,-2.18),Vector3(side*.45,.4,-2.19),Vector3(side*.52,.34,-2.19),Vector3(side*.78,.34,-2.18)],Color("b3c8d6"),Vector3(0,0,-1))
  tile(Vector3(side*.68,.31,2.085),Vector3(.39,.08,.035),red)
  cylinder(self,Vector3(side*.92,.05,.91),.065,.15,Color("878d96"),Vector3(side,0,0))
 for z in [-1.9,-1.63,-1.35,-1.07]:
  for side in [-1.,1.]: cylinder(self,Vector3(side*.68,.65,z),.025,.015,black)
 g.finish(self,"TechnicBodyPanels",self)
 # Rounded tire shoulders and deep radial rims.
 for i in range(4):
  var w:=Node3D.new(); w.name=("FrontWheel" if i<2 else "RearWheel")+str(i); w.position=Vector3(-.87 if i%2==0 else .87,.12,-1.45 if i<2 else 1.35); add_child(w)
  var tire:=TorusMesh.new(); tire.inner_radius=.20; tire.outer_radius=.35; tire.rings=32; tire.ring_segments=16
  for offset in [-.07,0.,.07]: mesh_node(w,tire,Vector3(offset,0,0),black,Vector3(0,0,PI/2))
  cylinder(w,Vector3.ZERO,.285,.25,black,Vector3.RIGHT)
  for side in [-1.,1.]:
   for j in range(12):
    var angle:=TAU*j/12
    var n:=RacingGeometry.box(w,Vector3(.025,.028,.235),Vector3(side*.14,sin(angle)*.125,cos(angle)*.125),Color("343a43")); n.rotation.x=-angle; n.material_override=mat(Color("343a43"))
   cylinder(w,Vector3(side*.16,0,0),.055,.055,Color("a1a7ab"),Vector3.RIGHT)
   var rim:=TorusMesh.new(); rim.inner_radius=.238; rim.outer_radius=.26; rim.rings=32; rim.ring_segments=8
   mesh_node(w,rim,Vector3(side*.143,0,0),Color("3e434c"),Vector3(0,0,PI/2))

 # Shorter stock-car proportions; tires remain circular.
 for child: Node3D in get_children():
  child.position.z *= LENGTH_FACTOR
  if not child.name.begins_with("FrontWheel") and not child.name.begins_with("RearWheel"):
   child.scale.z *= LENGTH_FACTOR
