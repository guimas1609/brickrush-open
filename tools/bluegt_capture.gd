extends SceneTree
func _initialize() -> void:
 call_deferred("capture")
func capture() -> void:
 root.size=Vector2i(1280,800)
 var world:=Node3D.new(); root.add_child(world)
 var env:=WorldEnvironment.new(); env.environment=Environment.new(); env.environment.background_mode=Environment.BG_COLOR; env.environment.background_color=Color("c2cbd7"); env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color=Color.WHITE; env.environment.ambient_light_energy=.45; world.add_child(env)
 var floor_mesh:=RacingGeometry.box(world,Vector3(200,.1,200),Vector3(0,-.27,0),Color("87939e"))
 var light:=DirectionalLight3D.new(); light.rotation_degrees=Vector3(-45,-35,0); light.light_energy=.9; light.shadow_enabled=true; world.add_child(light)
 floor_mesh.material_override.albedo_color=Color(.16,.19,.23)
 var fill:=DirectionalLight3D.new(); fill.rotation_degrees=Vector3(-30,145,0); fill.light_energy=.35; world.add_child(fill)
 var cam:=Camera3D.new(); world.add_child(cam); cam.fov=36; cam.current=true
 for num in [1]:
  var model: Node3D=load("res://scripts/blue_gt_model.gd").new(); model.identity=load("res://resources/bluegt_identity.tres"); world.add_child(model)
  for view in ["front","side","rear","detail","neutral"]:
   cam.position=Vector3(5,2.9,-6) if view=="front" else (Vector3(7,1.8,0) if view=="side" else Vector3(-5,2.8,6))
   if view=="detail": cam.position=Vector3(2.4,1.1,-3); cam.look_at(Vector3(.6,.35,-1.3))
   else: cam.look_at(Vector3(0,.45,0))
   if view=="neutral":
    for mesh in model.find_children("*","MeshInstance3D",true,false):
     var m:=StandardMaterial3D.new(); m.albedo_color=Color("87929f"); m.roughness=.5; mesh.material_override=m
   await process_frame
   await process_frame
   await RenderingServer.frame_post_draw
   var path: String="res://docs/bluegt%d-%s.png"%[num,view]
   root.get_texture().get_image().save_png(path)
   if view=="front": root.get_texture().get_image().save_png("res://assets/ui/previews/cars/bluegt%d.png"%num)
  model.queue_free(); await process_frame
 quit()
