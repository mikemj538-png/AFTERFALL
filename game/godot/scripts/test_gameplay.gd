extends SceneTree

var failures := 0
var game: Node3D
var player: AfterfallPlayer

func _initialize() -> void:
    call_deferred("_run")

func check(condition: bool, description: String) -> void:
    if condition:
        print("PASS: ", description)
    else:
        failures += 1
        push_error("FAIL: " + description)

func frames(count: int) -> void:
    for i in range(count):
        await physics_frame

func teleport(pos: Vector3) -> void:
    player.global_position = pos
    player.velocity = Vector3.ZERO
    player.reset_physics_interpolation()
    await frames(8)

func _run() -> void:
    if FileAccess.file_exists(AfterfallSaveManager.SAVE_PATH):
        push_error("Use isolated XDG_DATA_HOME (existing save will not be modified).")
        quit(2)
        return
    game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
    root.add_child(game)
    await frames(65)
    player = game.player
    check(player.is_on_floor() and absf(player.global_position.y) < 0.15, "Spawn settles on continuous terrain")
    check(player.spring_arm.collision_mask == AfterfallArt.WORLD_LAYER and player.spring_arm.shape != null, "Camera sweeps world geometry, excluding actors")
    check(game.get_node("AshenDistrict").find_children("*", "MeshInstance3D", true, false).size() > 100, "Imported environmental geometry exists")
    check(player._animator != null and player._animator.has_animation("walk"), "Character scene includes vendor locomotion clips")
    for infected in game.get_children():
        if infected is AfterfallInfected:
            infected.set_physics_process(false)
    var started := player.global_position
    Input.action_press("move_forward")
    await frames(35)
    Input.action_release("move_forward")
    check(player.global_position.z < started.z - 1.5, "Movement retains original walk speed and camera-relative direction")
    Input.action_press("move_forward")
    Input.action_press("sprint")
    await frames(30)
    Input.action_release("move_forward")
    Input.action_release("sprint")
    check(player.stamina < 95.0, "Sprint spends stamina")
    player._crouch_requested = true
    await frames(3)
    check(player.crouched and is_equal_approx(player._capsule.height, 1.25), "Crouch shrinks physical capsule")
    # Build a temporary test-only low ceiling; production art is unchanged.
    var ceiling := AfterfallArt.box_collision(game, player.global_position + Vector3.UP * 1.55, Vector3(3, 0.2, 3))
    await frames(3)
    player._crouch_requested = true
    await frames(3)
    check(player.crouched, "Cannot stand up through a low ceiling")
    ceiling.queue_free()
    await frames(3)
    player._crouch_requested = true
    await frames(3)
    check(not player.crouched and is_equal_approx(player._capsule.height, 1.8), "Standing restores full capsule")
    # Test an imported building's box collider face with actual player movement.
    await teleport(Vector3(19, 0.1, 17))
    Input.action_press("move_forward")
    await frames(55)
    Input.action_release("move_forward")
    check(player.global_position.z >= 15.0, "Solid industrial building blocks the player")

    # Stair ramp joins the original ruin's upper deck without jumping.
    await teleport(Vector3(-16, 0.05, -11.5))
    Input.action_press("move_forward")
    await frames(110)
    Input.action_release("move_forward")
    check(player.global_position.y > 2.8 and player.global_position.y < 3.5, "Sourced stair ramp reaches the first-floor deck")

    # Every original cache remains accessible and interactable by the normal path.
    await teleport(Vector3(6, 0.05, 5))
    check(is_instance_valid(game._nearest_pickup), "First supply cache is in interaction range")
    game._on_interact_requested()
    await frames(3)
    check(player.supplies == 1 and not game.has_node("SupplyCache_01"), "Collection updates inventory and removes cache")
    await teleport(Vector3(0, 0.05, -55))
    check(not game.completed and game.extraction_locked_until > 0, "Extraction is locked until three caches collected")
    await teleport(Vector3(-21, 0.05, -10))
    game._on_interact_requested()
    await frames(3)
    check(player.supplies == 2, "Ruin cache remains accessible")
    await teleport(Vector3(18, 0.05, -31))
    game._on_interact_requested()
    await frames(3)
    check(player.supplies == 3, "Third cache remains accessible")
    player.take_damage(30)
    await teleport(Vector3(2, 0.05, -16))
    game._on_interact_requested()
    await frames(3)
    check(is_equal_approx(player.health, 95.0), "Medical pickup retains healing behavior")
    await teleport(Vector3(-12, 0.05, 8))
    game._on_interact_requested()
    await frames(3)
    check(player.scrap == 1, "Scrap pickup remains accessible")
    await teleport(Vector3(0, 0.05, -55))
    check(game.completed, "Three caches unlock extraction")
    var save := AfterfallSaveManager.load_run()
    check(save.get("completed", false) and save.get("supplies", 0) == 3 and save.get("collected_pickup_ids", []).size() == 5, "Existing save format records completion and pickup IDs")
    game.queue_free()
    await frames(3)
    game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
    root.add_child(game)
    await frames(5)
    check(game.completed and game.player.supplies == 3 and not game.has_node("SupplyCache_02"), "Saved run reloads with collected items and completion intact")
    game.queue_free()
    await frames(3)
    AfterfallSaveManager.delete_run()
    print("AFTERFALL gameplay tests: ", failures, " failure(s)")
    quit(1 if failures else 0)
