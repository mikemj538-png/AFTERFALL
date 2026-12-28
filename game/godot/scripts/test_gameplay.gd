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
    var frontier: Node3D = game.get_node("AshenDistrict/Frontier")
    check(frontier.find_children("FrontierTerrain_*","MeshInstance3D",false,false).size() == 36, "World uses 36 independently culled terrain chunks")
    var terrain_on := AfterfallFrontier.has_imported_terrain()
    check(terrain_on == (AfterfallFrontier.terrain_id() != "starter"), "Terrain identity matches active local pack")
    if terrain_on:
        check(AfterfallFrontier.source_height_at(-300,-300) >= 0.0 and AfterfallFrontier.source_height_at(300,300) <= 30.0, "Source heightfield corner samples within configured elevation range")
        check(absf(AfterfallFrontier.height_at(0,17)) < 0.001 and absf(AfterfallFrontier.height_at(-160,80)) < 0.001, "Imported terrain preserves district and village ground elevations")
    for edge in [Vector2(100,-100),Vector2(-100,100),Vector2(0,100)]:
        var cast := PhysicsRayQueryParameters3D.create(Vector3(edge.x,70,edge.y),Vector3(edge.x,-10,edge.y),AfterfallArt.WORLD_LAYER)
        var hit: Dictionary = frontier.get_world_3d().direct_space_state.intersect_ray(cast)
        check(not hit.is_empty(), "Continuous terrain collision at chunk seam " + str(edge))

    check(player.spring_arm.collision_mask == AfterfallArt.WORLD_LAYER and player.spring_arm.shape != null, "Camera sweeps world geometry, excluding actors")
    check(AfterfallArt.slots().has("character/survivor") and AfterfallArt.slots().has("retro-urban/wall-a-flat"), "Realistic asset slot registry loaded")
    check(game.get_node("AshenDistrict").find_children("*", "MeshInstance3D", true, false).size() > 100, "Environment has imported meshes or explicit diagnostic geometry")
    check(player._animator != null or not player.find_children("MISSING_ASSET*", "Label3D", true, false).is_empty(), "Character has imported animation or explicit missing label")
    for asset in ["character/survivor", "character/infected", "retro-urban/detail-barrier-strong-damaged", "survival/box-large", "food/ration", "survival/bottle-large"]:
        var row: Dictionary = AfterfallArt.slots()[asset]
        var stem: String = AfterfallArt.ROOT + String(row["path"]).get_basename()
        if ResourceLoader.exists(stem + ".glb") or ResourceLoader.exists(stem + ".gltf") or ResourceLoader.exists(stem + ".fbx"):
            check(AfterfallArt._scene(asset) != null, "Real downloaded PBR scene passes import validation: " + asset)
        else:
            check(AfterfallArt._scene(asset) == null, "Absent model is not silently replaced: " + asset)

    var district := game.get_node("AshenDistrict")
    var briar := district.get_node("Frontier/Briarfield")
    for id in ["utility_box_01", "utility_box_02", "power_box_01", "portable_generator", "water_manhole_cover"]:
        var key: String = "utility/" + id
        var installed := ResourceLoader.exists(AfterfallArt.ROOT + String(AfterfallArt.slots()[key]["path"]))
        var accepted := AfterfallArt._scene(key) != null
        check(accepted == installed, "Utility asset import state matches installed PBR scene: " + id)
        check(district.has_node(id) == accepted, "Ashen District utility prop placement: " + id)
        if id != "power_box_01":
            check(briar.has_node(id) == accepted, "Briarfield utility prop placement: " + id)
    for key in ["building/briarfield-shop", "building/ashen-warehouse-interior", "building/ashen-ruined-landmark"]:
        check(AfterfallArt.slots().has(key), "Pending architecture slot registered: " + key)

    if AfterfallArt._scene("character/survivor") != null:
        check(player._animator != null, "Installed survivor drives the player animation controller")
        var survivor_bounds := AfterfallArt.character_bounds(player.visual_root)
        check(absf(survivor_bounds.size.y - 1.8) < 0.02 and absf(survivor_bounds.position.y) < 0.02, "Actual skinned survivor is 1.8m and grounded: %s" % str(survivor_bounds))
        for clip in ["idle", "walk", "sprint", "crouch", "jump", "fall", "die"]:
            var actual := AfterfallArt._clip_name(player._animator, clip)
            check(actual != "" and player._animator.get_animation(actual).get_track_count() > 0, "Survivor has animated " + clip)
    if AfterfallArt._scene("character/infected") != null:
        var found_infected := false
        for infected in game.get_children():
            if infected is AfterfallInfected:
                found_infected = true
                check(infected._animator != null, "Installed infected drives its animation controller")
                var infected_bounds := AfterfallArt.character_bounds(infected._visual)
                check(absf(infected_bounds.size.y - 1.75) < 0.02 and absf(infected_bounds.position.y) < 0.02, "Actual skinned infected matches its 1.75m collision capsule")
                for clip in ["idle", "walk", "attack-melee-right", "die"]:
                    var actual := AfterfallArt._clip_name(infected._animator, clip)
                    check(actual != "" and infected._animator.get_animation(actual).get_track_count() > 0, "Infected has animated " + clip)
                break
        check(found_infected, "Infected spawned for character validation")

    var tactical: AfterfallTacticalHUD = game.tactical_hud
    check(tactical != null and tactical.visible and tactical.equipment.is_empty(), "Native tactical HUD starts with no invented equipment")
    check(absf(tactical.heading) < 0.1 and tactical.zone == "Ashen District", "Compass and location reflect the starting world orientation")
    var saved_yaw := player.rotation.y
    player.rotation.y = -PI / 2.0
    game._refresh_hud()
    check(absf(tactical.heading - 90.0) < 0.1, "Live view rotation points the compass east")
    player.rotation.y = saved_yaw
    var original := [player.health, player.stamina, player.energy, player.hydration]
    player.health = 15.0
    player.stamina = 20.0
    player.energy = 5.0
    player.hydration = 24.0
    game._refresh_hud()
    check(tactical.values[0] == 15.0 and tactical.values[1] == 20.0 and tactical.values[2] == 5.0 and tactical.values[3] == 24.0, "Tactical HUD reads the four actual survival meters")
    check(tactical._status_icons.has(4) and tactical._status_icons.has(1) and tactical._status_icons.has(2) and tactical._status_icons.has(3), "Critical and low-state indicators reflect actual vitals")
    tactical.set_bleeding(true)
    check(tactical._status_icons.has(5), "Optional bleeding state can be supplied by future game systems")
    tactical.set_bleeding(false)
    player.health = original[0]
    player.stamina = original[1]
    player.energy = original[2]
    player.hydration = original[3]
    game._refresh_hud()
    check(tactical._status_icons.is_empty(), "Restored vitals clear temporary status ticks")
    tactical.set_equipment_readout({"name":"TEST EQUIPMENT","mode":"SAFE","magazine":4,"reserve":12})
    check(tactical._panels["equipment"].visible and tactical.equipment.magazine == 4 and tactical.equipment.reserve == 12, "Equipment readout accepts supplied inventory data")
    tactical.set_equipment_readout({})
    check(not tactical._panels["equipment"].visible, "Unequipped readout is hidden")
    var layout_probe := AfterfallTacticalHUD.new()
    root.add_child(layout_probe)
    for resolution in [Vector2(1920,1080), Vector2(3840,2160), Vector2(3440,1440), Vector2(2560,1080)]:
        layout_probe.size = resolution
        layout_probe._layout()
        var area := 0.0
        var within_bounds := true
        for key in layout_probe._rects:
            if layout_probe._panels[key].visible:
                var rect: Rect2 = layout_probe._rects[key]
                area += rect.get_area()
                within_bounds = within_bounds and Rect2(Vector2.ZERO, resolution).encloses(rect)
        check(within_bounds and area < resolution.x * resolution.y * 0.10, "HUD occupies <10%% and fits %s" % str(resolution))
    layout_probe.queue_free()

    var anim_probe := AnimationPlayer.new()
    var lib := AnimationLibrary.new()
    for clip in ["Standing_Idle", "Walk Forward", "Imported_Run_02"]:
        lib.add_animation(clip, Animation.new())
    anim_probe.add_animation_library("body", lib)
    check(AfterfallArt._clip_name(anim_probe, "idle") == "body/Standing_Idle" and AfterfallArt._clip_name(anim_probe, "walk") == "body/Walk Forward", "Common FBX locomotion names are resolved")
    anim_probe.set_meta("afterfall_clip_map", {"sprint": "body/Imported_Run_02"})
    check(AfterfallArt._clip_name(anim_probe, "sprint") == "body/Imported_Run_02", "Explicit imported clip mapping is resolved")
    anim_probe.free()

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
    var inventory_action := InputEventAction.new()
    inventory_action.action = "inventory"
    inventory_action.pressed = true
    player._unhandled_input(inventory_action)
    await frames(30)
    check(game.inventory_panel.visible and not game._hud_shell.visible, "Field inventory opens and suppresses the gameplay HUD")
    check(game.inventory_panel._character_view != null and game.inventory_panel._tiles.size() == 5, "Character preview and all five real item stacks exist")
    check(game.inventory_panel._nearby.get_child_count() > 0 and game._nearby_inventory.has(game.get_node("SupplyCache_01")), "Nearby inventory lists reachable loot")
    game._on_inventory_take(game.get_node("SupplyCache_02"))
    check(player.supplies == 0 and game.has_node("SupplyCache_02"), "Inventory cannot collect an out-of-range item")
    player.energy = 45.0
    var inventory_rations := player.rations
    game.inventory_panel._use.pressed.emit()
    check(player.rations == inventory_rations - 1 and player.energy > 80.0, "Inventory use button consumes a ration and restores game energy")
    var loot_button := game.inventory_panel._nearby.get_child(0) as Button
    check(loot_button != null, "Nearby loot has an actionable take button")
    if loot_button != null:
        loot_button.pressed.emit()
    await frames(3)
    game.inventory_panel.close_requested.emit()
    await frames(3)
    check(not player.inventory_open and not game.inventory_panel.visible and game._hud_shell.visible, "Close inventory restores gameplay HUD")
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
    player = game.player
    for infected in game.get_children():
        if infected is AfterfallInfected:
            infected.set_physics_process(false)
    check(AfterfallFrontier.HALF == 300.0 and AfterfallFrontier.LOCATIONS.size() == 7, "Frontier spans 600 m and includes seven named regions")
    check(game.get_node("AshenDistrict/Frontier").find_children("*","MultiMeshInstance3D",true,false).size()>50, "Woodland is batched for rendering")
    await teleport(Vector3(0,0.05,51))
    Input.action_press("move_back")
    await frames(130)
    Input.action_release("move_back")
    check(player.global_position.z>58.0 and player.is_on_floor(), "Former district boundary opens into continuous countryside")
    # Every new pickup can be reached and collected using the original interaction loop.
    var new_points := []
    for child in game.get_children():
        if child is AfterfallPickup:
            new_points.append([child.name,child.global_position])
    var inaccessible := []
    for point in new_points:
        var pos: Vector3 = point[1]
        await teleport(Vector3(pos.x,AfterfallFrontier.height_at(pos.x,pos.z)+0.05,pos.z))
        if not is_instance_valid(game._nearest_pickup) or game._nearest_pickup.name != point[0]:
            inaccessible.append(point[0])
            continue
        game._on_interact_requested()
        await frames(2)
        if game.has_node(NodePath(point[0])):
            inaccessible.append(point[0])
    check(new_points.size()==33 and inaccessible.is_empty(), "All 33 Frontier loot points are accessible after extraction: %s" % str(inaccessible))
    check(player.rations>1 and player.water>1 and player.wood>=2 and player.scrap>=1, "Scavenging stores food, water, wood and scrap")
    player.energy=45.0
    player.hydration=40.0
    var old_rations := player.rations
    var old_water := player.water
    check(player.consume("food") and player.consume("water") and player.energy>80.0 and player.hydration>80.0 and player.rations==old_rations-1 and player.water==old_water-1, "Food and water consumption updates meters and stock")
    var action := InputEventAction.new()
    action.action="camera_mode"
    action.pressed=true
    player._unhandled_input(action)
    check(player.first_person and not player.visual_root.visible and player.spring_arm.spring_length==0.0, "First person switches camera and hides body")
    player._unhandled_input(action)
    check(not player.first_person and player.visual_root.visible and player.spring_arm.spring_length==4.5, "Third person restores camera and body")
    action.action="world_map"
    player._unhandled_input(action)
    await frames(14)
    check(player.map_open and game.world_map.visible, "World map toggles open")
    player._unhandled_input(action)
    await frames(2)
    check(not player.map_open, "World map toggles closed")
    await teleport(Vector3(35,0.05,51))
    player.rotation.y=0
    var old_wood := player.wood
    var old_scrap := player.scrap
    check(game._try_build_camp() and game.has_node("SurvivorCamp") and player.wood==old_wood-2 and player.scrap==old_scrap-1, "Camp crafting consumes resources and places shelter on valid ground")
    check(not game._try_build_camp(), "Only one persistent camp may be pitched")
    if game.camp_position is Vector3:
        var camp: Vector3=game.camp_position
        await teleport(camp+Vector3(0,0.05,2.0))
        player.health=60.0
        player.stamina=50.0
        check(game._try_rest() and player.health==70.0 and player.stamina==100.0, "Camp rest restores condition and stamina")
        check(not game._try_rest(), "Camp rest has a cooldown")
    await teleport(Vector3(0,0.05,195))
    game._save_progress()
    save = AfterfallSaveManager.load_run()
    check(save.get("camp_position",null) is Array and save.get("wood",0)==player.wood and save.get("position",[])[2]>190.0, "Frontier save records camp, resources and distant position")
    game.queue_free()
    await frames(3)
    game=(load("res://scenes/main.tscn") as PackedScene).instantiate()
    root.add_child(game)
    await frames(8)
    check(game.player.global_position.z>190.0 and game.has_node("SurvivorCamp") and game.player.wood==save.get("wood"), "Frontier save restores distant position and persistent camp (pos=%s camp=%s wood=%s)" % [str(game.player.global_position),str(game.has_node("SurvivorCamp")),str(game.player.wood)])
    game.queue_free()
    await frames(3)
    AfterfallSaveManager.delete_run()
    print("AFTERFALL gameplay tests: ", failures, " failure(s)")
    quit(1 if failures else 0)
