extends Node3D
const G=preload("res://scripts/lego_geometry.gd")
const LENGTH_FACTOR:=1.0
const BLUE=Color("0733ad")
const BLACK=Color("10151e")
var identity: Resource
var g=G.new()
func mat(c: Color) -> StandardMaterial3D:
 var m:=StandardMaterial3D.new(); m.albedo_color=c.srgb_to_linear().lerp(c,.35); m.roughness=.29; m.emission_enabled=true; m.emission=c.srgb_to_linear(); m.emission_energy_multiplier=.08; return m
func node(mesh: Mesh,at: Vector3,c: Color,parent: Node3D=self) -> MeshInstance3D:
 var n:=MeshInstance3D.new(); n.mesh=mesh; n.position=at; n.material_override=mat(c); parent.add_child(n); return n
func box(at: Vector3,size: Vector3,c: Color,rot: Vector3=Vector3.ZERO) -> void: g.brick(at,size,c,Basis.from_euler(rot))
func beam(a: Vector3,b: Vector3,r: float,c: Color) -> void: g.brick((a+b)/2,Vector3(r,a.distance_to(b),r),c,Basis(Quaternion(Vector3.UP,(b-a).normalized())))
func face(points: Array,c: Color,normal: Vector3) -> MeshInstance3D:
 var t:=SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); G._polygon(t,points,normal.normalized()); var n:=node(t.commit(),Vector3.ZERO,c); n.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED; return n
func pin(at: Vector3,axis: Vector3=Vector3.UP) -> void:
 var m:=TorusMesh.new(); m.inner_radius=.018; m.outer_radius=.036; m.rings=12; m.ring_segments=8
 var n:=node(m,at,BLACK); n.quaternion=Quaternion(Vector3.UP,axis)
func label(value: String,at: Vector3,rot: Vector3,size: float,c: Color) -> void:
 var n:=Label3D.new(); n.text=value; n.font_size=96; n.pixel_size=size; n.position=at; n.rotation=rot; n.modulate=c; n.outline_size=3; add_child(n)
func _ready() -> void:
 # New GT proportions: independent surfaces, no global compression.
 box(Vector3(0,-.09,0),Vector3(1.85,.13,4.25),BLACK)
 for side in [-1.,1.]:
  # Lower door and continuous shoulder.
  box(Vector3(side*.91,.22,.02),Vector3(.18,.43,1.83),BLUE)
  box(Vector3(side*.91,-.01,0),Vector3(.24,.1,1.9),BLACK)
  box(Vector3(side*.94,-.055,0),Vector3(.18,.025,1.93),Color("d62131"))
  for axle in [-1.45,1.35]:
   var t:=SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
   for j in range(40):
    var a:=PI*j/40; var b:=PI*(j+1)/40
    var p:=Vector3(side*1.035,.12+sin(a)*.395,axle+cos(a)*.395)
    var q:=Vector3(side*1.035,.12+sin(b)*.395,axle+cos(b)*.395)
    var u:=Vector3(side*.97,.12+sin(a)*.55,axle+cos(a)*.55)
    var v:=Vector3(side*.97,.12+sin(b)*.55,axle+cos(b)*.55)
    G._polygon(t,[p,q,v,u],Vector3(side,.2,0))
    G._polygon(t,[u,v,Vector3(side*.68,v.y-.035,v.z),Vector3(side*.68,u.y-.035,u.z)],Vector3(0,1,0))
   var f:=node(t.commit(),Vector3.ZERO,BLUE); f.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
   for z in [axle-.48,axle+.48]: pin(Vector3(side*1.025,.42,z),Vector3(side,0,0))
  for z in [-2.02,1.96]: box(Vector3(side*.91,.2,z),Vector3(.22,.45,.27),BLUE)
  # Sculpted roofline and window frame.
  face([Vector3(side*.84,.58,-.79),Vector3(side*.64,.97,-.27),Vector3(side*.64,.97,.52),Vector3(side*.84,.58,1.02)],Color("172836"),Vector3(side,0,0))
  beam(Vector3(side*.85,.55,-.83),Vector3(side*.65,1,-.29),.065,BLUE)
  beam(Vector3(side*.85,.55,1.09),Vector3(side*.65,1,.56),.095,BLUE)
  beam(Vector3(side*.65,1,-.29),Vector3(side*.65,1,.56),.065,BLUE)
  beam(Vector3(side*.84,.58,.4),Vector3(side*.65,.98,.32),.04,BLACK)
  box(Vector3(side*.92,.59,-.58),Vector3(.19,.1,.22),Color("d51a2f"))
  # UV-mapped door graphic, mirrored on passenger side for outward-facing text.
  var panel:=PlaneMesh.new(); panel.size=Vector2(1.81,.43)
  var decal:=node(panel,Vector3(side*1.006,.235,.015),Color.WHITE)
  decal.rotation=Vector3(0,0,-side*PI/2); decal.rotate_object_local(Vector3.UP,side*PI/2)
  var dm:=StandardMaterial3D.new(); dm.albedo_texture=load("res://assets/blue_gt/livery.svg"); dm.uv1_scale=Vector3(-1,1,1); dm.uv1_offset=Vector3(1,0,0); dm.roughness=.32; dm.cull_mode=BaseMaterial3D.CULL_DISABLED; decal.material_override=dm
  for z in [-.7,-.33,.04,.41,.78]: pin(Vector3(side*1.014,.44,z),Vector3(side,0,0))
  label("MICHELIN",Vector3(side*1.045,.57,-1.45),Vector3(0,side*PI/2,0),.00058,Color.WHITE)
 # Smooth sloping hood, split into broad molded panels.
 for side in [-1.,1.]:
  for strip in range(12):
   var x0: float=.015+strip*.064
   var x1: float=x0+.064
   var drop0: float=pow(x0/.8,3)*.07
   var drop1: float=pow(x1/.8,3)*.07
   face([Vector3(side*x0,.51-drop0,-2.08),Vector3(side*x1,.51-drop1,-2.08),Vector3(side*x1,.62-drop1,-.83),Vector3(side*x0,.62-drop0,-.83)],BLUE,Vector3.UP)
  for z in [-1.8,-1.58,-1.36]: box(Vector3(side*.5,.59+(z+1.8)*.07,z),Vector3(.3,.035,.05),BLACK,Vector3(.12,0,0))
  for z in [-1.96,-.93]: pin(Vector3(side*.69,.53 if z< -1 else .59,z))
 face([Vector3(-.82,.59,-.82),Vector3(.82,.59,-.82),Vector3(.63,.98,-.29),Vector3(-.63,.98,-.29)],Color("12222e"),Vector3(0,1,-1))
 face([Vector3(-.83,.58,1.08),Vector3(-.63,.98,.56),Vector3(.63,.98,.56),Vector3(.83,.58,1.08)],Color("14232e"),Vector3(0,1,1))
 for x in [-.33,.33]: box(Vector3(x,1.005,.14),Vector3(.65,.06,.88),BLUE)
 for z in [-.26,.56]: box(Vector3(0,.998,z),Vector3(1.34,.045,.05),BLACK)
 label("Red Bull",Vector3(0,1.039,.12),Vector3(-PI/2,0,0),.00165,Color.WHITE)
 label("Red Bull",Vector3(0,.559,-1.47),Vector3(-PI/2+.08,0,0),.0014,Color.WHITE)
 for side in [-1.,1.]:
  label("viaplay",Vector3(side*1.012,.4,.73),Vector3(0,side*PI/2,0),.00065,Color.WHITE)
  label("DEKRA",Vector3(side*1.014,.1,-.69),Vector3(0,side*PI/2,0),.0004,Color.WHITE)
  # Deep side air outlet behind front wheel.
  box(Vector3(side*.955,.36,-.86),Vector3(.08,.15,.18),BLACK)
 # Nose ducts, narrow lamps and layered splitter.
 box(Vector3(0,.2,-2.12),Vector3(1.79,.34,.13),BLUE)
 # Oval recessed GT grille with rounded perimeter.
 var grille:=SurfaceTool.new(); grille.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in range(48):
  var a:=TAU*j/48; var b:=TAU*(j+1)/48
  G._polygon(grille,[Vector3(0,.22,-2.205),Vector3(cos(a)*.57,.22+sin(a)*.15,-2.205),Vector3(cos(b)*.57,.22+sin(b)*.15,-2.205)],Vector3(0,0,-1))
 node(grille.commit(),Vector3.ZERO,BLACK)
 for j in range(48):
  var a:=TAU*j/48; var b:=TAU*(j+1)/48
  beam(Vector3(cos(a)*.59,.22+sin(a)*.16,-2.213),Vector3(cos(b)*.59,.22+sin(b)*.16,-2.213),.018,Color("6b7380"))
 for j in range(3):
  var a:=TAU*j/3+PI/2
  beam(Vector3(0,.22,-2.235),Vector3(cos(a)*.07,.22+sin(a)*.07,-2.235),.012,Color("c7ced7"))
 for x in [-.45,-.3,-.15,0.,.15,.3,.45]: box(Vector3(x,.18,-2.211),Vector3(.012,.15,.012),Color("434a53"))
 box(Vector3(0,-.04,-2.18),Vector3(2.07,.055,.26),BLACK)
 for side in [-1.,1.]:
  box(Vector3(side*.72,.35,-2.2),Vector3(.44,.09,.035),BLACK,Vector3(0,0,side*.1))
  box(Vector3(side*.72,.37,-2.225),Vector3(.34,.022,.018),Color("d2e6ee"),Vector3(0,0,side*.1))
  box(Vector3(side*.78,.12,-2.2),Vector3(.22,.16,.025),BLACK)
  box(Vector3(side*.92,.01,-2.22),Vector3(.24,.025,.19),Color("d81c30"))
 # Panel latches, sculpted sill detail and cabin roll cage.
 for side in [-1.,1.]:
  for z in [-.65,.65]:
   box(Vector3(side*1.013,.035,z),Vector3(.013,.055,.2),Color("5a6372"))
  for z in [-.5,-.2,.1,.4]: pin(Vector3(side*.65,1.041,z))
  beam(Vector3(side*.58,.35,.5),Vector3(side*.58,.87,.35),.048,Color("b5bec7"))
  box(Vector3(side*.35,.37,.28),Vector3(.4,.13,.5),BLACK)
  box(Vector3(side*.35,.61,.55),Vector3(.4,.45,.1),BLACK,Vector3(.12,0,0))
  # Hood edge stripe echoes the reference's red racing lines.
  beam(Vector3(side*.73,.48,-1.99),Vector3(side*.73,.59,-.9),.016,Color("d22432"))
 # Close the upper nose and lower windscreen seams with shaped panels.
 face([Vector3(-.77,.47,-2.08),Vector3(.77,.47,-2.08),Vector3(.89,.36,-2.19),Vector3(-.89,.36,-2.19)],BLUE,Vector3(0,1,-1))
 box(Vector3(0,.59,-.79),Vector3(1.59,.035,.08),BLACK)
 # Tail shoulders, diffuser and large rear wing.
 box(Vector3(0,.49,1.56),Vector3(1.65,.16,.97),BLUE)
 box(Vector3(0,.18,2.04),Vector3(1.89,.38,.12),BLUE)
 box(Vector3(0,.02,2.12),Vector3(1.7,.12,.17),BLACK)
 for side in [-1.,1.]:
  box(Vector3(side*.66,.35,2.112),Vector3(.52,.045,.025),Color("db2033"))
  beam(Vector3(side*.5,.54,1.75),Vector3(side*.5,.96,2.07),.065,BLACK)
  box(Vector3(side*1.03,1.005,2.06),Vector3(.05,.2,.41),BLUE)
 box(Vector3(0,.99,2.06),Vector3(2.06,.07,.4),BLACK,Vector3(-.1,0,0))
 label("AMG",Vector3(0,1.041,2.07),Vector3(-PI/2,0,0),.0024,Color.WHITE)
 for x in [-.6,-.3,0,.3,.6]: box(Vector3(x,-.03,2.17),Vector3(.028,.14,.27),BLACK)
 g.finish(self,"BlueGTTechnic",self)
 for i in range(4):
  var w:=Node3D.new(); w.name=("FrontWheel" if i<2 else "RearWheel")+str(i); w.position=Vector3(-.87 if i%2==0 else .87,.12,-1.45 if i<2 else 1.35); add_child(w)
  var tm:=TorusMesh.new(); tm.inner_radius=.22; tm.outer_radius=.35; tm.rings=40; tm.ring_segments=16
  for x in [-.08,0.,.08]: var n:=node(tm,Vector3(x,0,0),BLACK,w); n.rotation.z=PI/2
  var rim:=CylinderMesh.new(); rim.top_radius=.25; rim.bottom_radius=.25; rim.height=.27; rim.radial_segments=40
  var rn:=node(rim,Vector3.ZERO,BLACK,w); rn.rotation.z=PI/2
  for side in [-1.,1.]:
   for j in range(14):
    var a:=TAU*j/14
    var n:=RacingGeometry.box(w,Vector3(.025,.024,.22),Vector3(side*.15,sin(a)*.13,cos(a)*.13),Color("414650")); n.rotation.x=-a
   var ring:=TorusMesh.new(); ring.inner_radius=.272; ring.outer_radius=.279; ring.rings=40; ring.ring_segments=6
   var rr:=node(ring,Vector3(side*.17,0,0),Color("b6c9d9"),w); rr.rotation.z=PI/2
   var hub:=SphereMesh.new(); hub.radius=.046; hub.height=.092; node(hub,Vector3(side*.175,0,0),Color("9097a0"),w)

 # A low-cost fill affects only this vehicle, including detached wheel meshes.
 for mesh in find_children("*","GeometryInstance3D",true,false): mesh.layers=1<<14
 var fill:=OmniLight3D.new(); fill.name="BodyworkFill"; fill.position=Vector3(0,1.8,.8); fill.omni_range=5; fill.light_energy=.8; fill.light_color=Color("c5d8ed"); fill.light_cull_mask=1<<14; fill.shadow_enabled=false; add_child(fill)
