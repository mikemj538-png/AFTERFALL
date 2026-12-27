extends SceneTree

func _initialize() -> void:
    call_deferred("_capture_preview")

func _capture_preview() -> void:
    var packed := load("res://scenes/main.tscn") as PackedScene
    if packed == null:
        push_error("Could not load AFTERFALL main scene")
        quit(2)
        return
    var scene := packed.instantiate()
    root.add_child(scene)
    # Allow the player to settle, the spring arm to resolve, and the first
    # rendered frame to finish. A headless dummy renderer cannot capture this.
    for i in range(45):
        await physics_frame
    await RenderingServer.frame_post_draw
    var viewport := root.get_viewport()
    var image := viewport.get_texture().get_image()
    image.resize(1600, 900, Image.INTERPOLATE_LANCZOS)
    var output_dir := OS.get_environment("GITHUB_WORKSPACE").path_join("artifacts")
    DirAccess.make_dir_recursive_absolute(output_dir)
    var output_path := output_dir.path_join("afterfall-gameplay-preview.png")
    var error := image.save_png(output_path)
    if error != OK:
        push_error("Failed to save gameplay screenshot: %s" % error)
        quit(3)
        return
    print("Gameplay screenshot saved: ", output_path)
    quit()
