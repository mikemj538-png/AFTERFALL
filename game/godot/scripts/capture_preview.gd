extends SceneTree

func _initialize() -> void:
    call_deferred("_capture_preview")

func _capture(output_dir: String, filename: String) -> bool:
    # Wait for completed drawing, not a dummy/headless viewport.
    await RenderingServer.frame_post_draw
    var image := root.get_viewport().get_texture().get_image()
    if image == null or image.is_empty():
        push_error("Empty preview: "+filename)
        return false
    image.resize(1600,900,Image.INTERPOLATE_LANCZOS)
    var error := image.save_png(output_dir.path_join(filename))
    if error != OK:
        push_error("Failed to save gameplay screenshot: %s" % error)
        return false
    print("Gameplay screenshot saved: ",output_dir.path_join(filename))
    return true

func _capture_preview() -> void:
    var packed := load("res://scenes/main.tscn") as PackedScene
    if packed == null:
        push_error("Could not load AFTERFALL main scene")
        quit(2)
        return
    var scene := packed.instantiate()
    root.add_child(scene)
    var output_dir := OS.get_environment("GITHUB_WORKSPACE").path_join("artifacts")
    DirAccess.make_dir_recursive_absolute(output_dir)
    # Start and settle normally. Each frame below is rendered by the game.
    for i in range(45):
        await physics_frame
    if not await _capture(output_dir,"afterfall-gameplay-preview.png"):
        quit(3)
        return
    # Second actual gameplay view from an authored location in the new world.
    # Move the same playable actor, not a fabricated image or concept camera.
    var player: AfterfallPlayer = scene.player
    player.global_position=Vector3(-160,1.0,108)
    player.velocity=Vector3.ZERO
    player.rotation.y=0
    player.reset_physics_interpolation()
    for i in range(45):
        await physics_frame
    if not await _capture(output_dir,"afterfall-frontier-preview.png"):
        quit(3)
        return
    player.map_open=true
    for i in range(20):
        await physics_frame
    if not await _capture(output_dir,"afterfall-map-preview.png"):
        quit(3)
        return
    quit()
