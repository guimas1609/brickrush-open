extends BrickAssembly

# One chassis-mounted halo is visible from both cameras, in vehicle metres.
const WIDTH: float = 0.95
const SECTION: float = 0.078

func _ready() -> void:
	name = "Halo"
	var black := Color("10151b")
	var red := Color("b90812")
	var previous := Vector3.ZERO
	for i: int in range(41):
		var angle := -PI*0.5 + PI*float(i)/40.0
		var point := Vector3((WIDTH-SECTION)*0.5*sin(angle),0.65+0.035*cos(angle),0.55-1.53*cos(angle))
		if i > 0:
			_link(previous,point,black)
		previous = point
	for side: float in [-1.0,1.0]:
		_link(Vector3(side*0.436,0.21,0.55),Vector3(side*0.436,0.65,0.55),black)
		brick(Vector3(side*0.436,0.23,0.55),Vector3(0.11,0.14,0.18),red)
	_link(Vector3(0,0.04,-0.98),Vector3(0,0.685,-0.98),black,0.045)
	finish()

func _link(a: Vector3,b: Vector3,color: Color,width: float = SECTION) -> void:
	var direction := b-a
	var basis := Basis(Quaternion(Vector3.UP,direction.normalized()))
	brick((a+b)*0.5,Vector3(width,direction.length()+0.008,SECTION),color,false,basis)
