extends SceneTree

var failures := 0
func _initialize() -> void:
    call_deferred("_run")
func check(ok: bool,message: String) -> void:
    if ok:
        print("PASS: ",message)
    else:
        failures += 1
        push_error("FAIL: "+message)
func frames(count: int) -> void:
    for i in count:
        await physics_frame
func _run() -> void:
    if not AfterfallWorldPlan.enabled() or FileAccess.file_exists(AfterfallSaveManager.active_path()):
        push_error("Test requires installed heightfield and isolated XDG_DATA_HOME.")
        quit(2)
        return
    var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
    root.add_child(game)
    await frames(70)
    var plan: AfterfallWorldPlan = game.world_plan
    var player: AfterfallPlayer = game.player
    check(game.district is AfterfallWasteland and plan != null,"New terrain world selected automatically")
    check(AfterfallWorldPlan.HALF==2000.0 and plan.locations.size()==7,"4km world and seven terrain-adaptive sites")
    check(game.district.get_node("WastelandTerrain").get_child_count()==68,"64 terrain chunks plus four boundary colliders")
    check(plan.roads.size()>30,"Terrain-aware road routes produced")
    check(player.is_on_floor() and absf(player.global_position.y-plan.height_at(player.global_position.x,player.global_position.z))<0.2,"Player spawns on new terrain")
    check(Vector2(player.global_position.x,player.global_position.z).distance_to(plan.spawn)<2.0,"New spawn uses selected Ashen District")
    check(game.world_map.plan==plan,"Field map uses new terrain layout")
    for p in [Vector2(-1500,-1500),Vector2(0,0),Vector2(500,1000),Vector2(137,268)]:
        var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x,340,p.y),Vector3(p.x,-10,p.y),AfterfallArt.WORLD_LAYER)
        var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
        check(not hit.is_empty() and absf(hit.position.y-plan.height_at(p.x,p.y))<0.1,"Terrain collision matches interpolated elevation at "+str(p))
    var cache := game.get_node("SupplyCache_01") as Node3D
    player.global_position = cache.global_position+Vector3(0,0.05,0.5)
    player.velocity = Vector3.ZERO
    await frames(12)
    check(is_instance_valid(game._nearest_pickup),"First recovery cache reachable")
    game._on_interact_requested()
    await frames(5)
    check(player.supplies==1,"New map recovery pickup uses existing inventory")
    game._save_progress()
    check(AfterfallSaveManager.active_path()==AfterfallSaveManager.WASTELAND_SAVE_PATH and not FileAccess.file_exists(AfterfallSaveManager.SAVE_PATH),"Old save untouched; new map uses separate save")
    var state := AfterfallSaveManager.load_run()
    check(state.get("supplies",0)==1 and String(state.get("terrain_id","")).begins_with("wasteland-v2:"),"New map progress persists")
    game.queue_free()
    await frames(4)
    game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
    root.add_child(game)
    await frames(35)
    check(game.player.supplies==1 and not game.has_node("SupplyCache_01"),"Reload keeps collected recovery cache")
    AfterfallSaveManager.delete_run()
    print("AFTERFALL wasteland tests: %d failures"%failures)
    quit(0 if failures==0 else 1)
