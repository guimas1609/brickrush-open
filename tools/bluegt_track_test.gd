extends SceneTree
func _initialize() -> void:
 call_deferred("run")
func run() -> void:
 root.size=Vector2i(1280,800)
 var selection=root.get_node("GameSelection")
 selection.selected_car=selection.index_for("bluegt"); selection.selected_mode="arena"; selection.launched_from_menu=true
 var scene: Node=load("res://scenes/cristo_technic.tscn").instantiate(); root.add_child(scene)
 for frame in range(300):
  await process_frame
  var current=scene.get("car")
  if current:
   current.driver.automated=true; current.driver.throttle=0; current.driver.brake=1
   break
 await create_timer(2).timeout
 var car=scene.get("car")
 if car:
  print("STOCK_CHECK mass=",car.mass," wheels=",car.wheel_rotors.size()," position=",car.global_position)
 if car:
  car.reset_to(scene.track.spawn_transform()); car.driver.brake=0
  car.driver.automated=true; car.driver.throttle=.65
  await create_timer(3).timeout
  print("DRIVE_SPEED ",car.linear_velocity.length())
  car.driver.throttle=0; car.driver.brake=1
  await create_timer(2).timeout
  print("BRAKE_SPEED ",car.linear_velocity.length())
 if car:
  car.driver.brake=0; car.driver.throttle=.4
  for steering in [-.35,.35]:
   car.driver.steering=steering; await create_timer(1).timeout
   print("STEER_CHECK ",steering," grounded=",car.grounded_wheels)
  car.driver.throttle=0; car.driver.steering=0
  for i in range(4): car._apply_collision_damage()
  await create_timer(3).timeout
  car.restore_durability(); car.reset_to(scene.track.spawn_transform())
  await create_timer(1).timeout
  print("RECOVERY_CHECK ",car.durability," broken=",car.broken)
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://docs/bluegt-track.png")
 quit()
