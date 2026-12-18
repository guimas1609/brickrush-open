extends SceneTree
func _initialize() -> void: call_deferred("test")
func test() -> void:
 load("res://scripts/driver_input.gd").configure()
 for id in ["p16lego","mototaxi","bluegt"]:
  var car=load("res://scripts/car.gd").new(); car.build_default_visuals=false; car.freeze=true; root.add_child(car)
  var assembly=load("res://scripts/prototype_assembly.gd").new(); assembly.car=car; assembly.identity=load("res://resources/%s_identity.tres"%id); car.add_child(assembly)
  var cameras=load("res://scripts/cameras.gd").new(); cameras.car=car; root.add_child(cameras); assembly.configure_camera(cameras)
  await process_frame
  assert(is_instance_valid(assembly.model)); assert(car.wheel_rotors.size()==4)
  print("REGRESSION_OK ",id)
  cameras.queue_free(); car.queue_free(); await process_frame
 var menu: Control=load("res://scenes/main_menu.tscn").instantiate(); root.add_child(menu)
 await process_frame
 menu.car_index=0; menu._refresh()
 assert(menu.CARS[0].id=="bluegt")
 print("MENU_OK bluegt")
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://docs/bluegt-menu.png")
 quit()
