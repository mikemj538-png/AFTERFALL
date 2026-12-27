extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const INFECTED_SCRIPT = preload("res://scripts/infected.gd")
const PICKUP_SCRIPT = preload("res://scripts/pickup.gd")

var player: AfterfallPlayer
var district: AfterfallDistrict
var world_map: AfterfallFrontierMap
var energy_bar: ProgressBar
var hydration_bar: ProgressBar
var energy_label: Label
var hydration_label: Label
var sector_label: Label
var clock_label: Label
var notice_label: Label
var explored: Array = []
var world_minutes := 570.0
var camp_position: Variant = null
var _camp_request := false
var _rest_request := false
var _camp_cooldown := 0.0
var _notice_timer := 0.0
var _autosave := 0.0
var _world_tick := 0.0
var _map_tick := 0.0
var hud: CanvasLayer
var status_label: Label
var health_bar: ProgressBar
var health_label: Label
var stamina_label: Label
var _check_saved_position := false
var _restore_wait_frames := 3
var stamina_bar: ProgressBar
var prompt_label: Label
var route_label: Label
var extraction_locked_until := 0
var _nearest_pickup: Area3D
var objective_label: Label
var inventory_panel: PanelContainer
var inventory_label: Label
var extraction_zone: Area3D
var completed := false
var failed := false
var supply_goal := 3
var save_data: Dictionary = {}
var collected_pickup_ids: Array = []

func _ready() -> void:
    save_data = AfterfallSaveManager.load_run()
    collected_pickup_ids = save_data.get("collected_pickup_ids", [])
    completed = bool(save_data.get("completed", false))
    explored = save_data.get("explored", [])
    world_minutes = fposmod(float(save_data.get("world_minutes",570.0)),1440.0)
    _camp_cooldown = clampf(float(save_data.get("camp_cooldown",0.0)),0.0,40.0)
    var camp: Variant = save_data.get("camp_position",null)
    if camp is Array and camp.size() == 3:
        camp_position = Vector3(float(camp[0]),float(camp[1]),float(camp[2]))
    district = AfterfallDistrict.new()
    district.name = "AshenDistrict"
    add_child(district)
    _build_player()
    _build_infected()
    _build_pickups()
    _build_extraction()
    if camp_position is Vector3:
        _spawn_camp(camp_position)
    _build_hud()
    _update_world_clock()
    _refresh_hud()
    _refresh_inventory()

func _build_player() -> void:
    player = PLAYER_SCRIPT.new()
    player.name = "Survivor"
    player.position = Vector3(0, 1.0, 17.0)
    player.stats_changed.connect(_refresh_hud)
    player.inventory_changed.connect(_refresh_inventory)
    player.interact_requested.connect(_on_interact_requested)
    player.player_died.connect(_on_player_died)
    player.camp_requested.connect(func(): _camp_request = true)
    player.rest_requested.connect(func(): _rest_request = true)
    add_child(player)
    if not save_data.is_empty():
        player.health = clampf(float(save_data.get("health", 100.0)), 0.0, 100.0)
        player.stamina = clampf(float(save_data.get("stamina", 100.0)), 0.0, 100.0)
        player.supplies = maxi(0, int(save_data.get("supplies", 0)))
        player.scrap = maxi(0, int(save_data.get("scrap", 0)))
        player.wood = maxi(0, int(save_data.get("wood", 0)))
        player.rations = maxi(0,int(save_data.get("rations",1)))
        player.water = maxi(0,int(save_data.get("water",1)))
        player.energy = clampf(float(save_data.get("energy",100.0)),0.0,100.0)
        player.hydration = clampf(float(save_data.get("hydration",100.0)),0.0,100.0)
        var saved_position: Variant = save_data.get("position", null)
        if saved_position is Array and saved_position.size() == 3:
            player.position = Vector3(float(saved_position[0]), float(saved_position[1]), float(saved_position[2]))
            _check_saved_position = true
    player.stats_changed.emit()
    player.inventory_changed.emit()

func _build_infected() -> void:
    var positions := [Vector3(-9,1,-2),Vector3(11,1,-17),Vector3(-31,1,-22),Vector3(17,1,-42),
        Vector3(-7,1,-198),Vector3(15,1,-188),Vector3(-17,1,-220),
        Vector3(-153,1,-130),Vector3(-176,1,-151),Vector3(-142,1,-151),
        Vector3(149,1,-133),Vector3(177,1,-146),Vector3(156,1,-163),
        Vector3(-147,1,84),Vector3(-178,1,79),Vector3(-161,1,95),
        Vector3(151,1,90),Vector3(174,1,73),Vector3(165,1,102),
        Vector3(8,1,201),Vector3(-7,1,224),Vector3(20,1,224)]
    for i in range(positions.size()):
        var infected: AfterfallInfected = INFECTED_SCRIPT.new()
        infected.name = "Infected_%02d" % (i + 1)
        infected.position = positions[i]
        infected.position.y += AfterfallFrontier.height_at(infected.position.x,infected.position.z)
        infected.move_speed = 2.05 + (i % 3) * 0.16
        infected.wander_radius = 1.2 if i < 4 else 4.0
        infected.target = player
        infected.variant = "character-male-a" if i % 2 == 0 else "character-male-d"
        add_child(infected)

func _build_pickups() -> void:
    _spawn_pickup("SupplyCache_01", Vector3(6, 0.3, 5), "supply", "Medical crate")
    _spawn_pickup("SupplyCache_02", Vector3(-21, 0.3, -10), "supply", "Field supplies")
    _spawn_pickup("SupplyCache_03", Vector3(18, 0.3, -31), "supply", "Ration cache")
    _spawn_pickup("Medical_01", Vector3(2, 0.3, -16), "medical", "Medical supplies")
    _spawn_pickup("Scrap_01", Vector3(-12, 0.3, 8), "scrap", "Scrap")
    # Stable, hand-authored loot points; the original three caches stay intact.
    var caches := [
        ["North",[Vector2(-14,-201),Vector2(-12,-203),Vector2(8,-199),Vector2(4,-216),Vector2(-8,-215)]],
        ["Pine",[Vector2(-175,-129),Vector2(-173,-129),Vector2(-147,-133),Vector2(-181,-134),Vector2(-170,-148)]],
        ["Depot",[Vector2(174,-128),Vector2(171,-128),Vector2(150,-133),Vector2(148,-151),Vector2(163,-161)]],
        ["Briar",[Vector2(-146,97),Vector2(-144,97),Vector2(-153,87),Vector2(-175,101),Vector2(-167,70)]],
        ["East",[Vector2(174,97),Vector2(176,97),Vector2(152,86),Vector2(149,100),Vector2(173,77)]],
        ["South",[Vector2(-15,231),Vector2(-13,231),Vector2(10,219),Vector2(-20,224),Vector2(14,203)]]
    ]
    var kinds := ["food","water","wood","wood","scrap"]
    var titles := ["Field ration","Water bottle","Salvaged wood","Salvaged wood","Metal scrap"]
    for site in caches:
        for i in range(kinds.size()):
            var p: Vector2 = site[1][i]
            _spawn_pickup("%s_%s_%d" % [site[0],kinds[i],i],Vector3(p.x,AfterfallFrontier.height_at(p.x,p.y)+0.3,p.y),kinds[i],titles[i])
    # Additional supplies near the original start ease the transition to open-world play.
    _spawn_pickup("StartFood",Vector3(10,0.3,21),"food","Field ration")
    _spawn_pickup("StartWater",Vector3(-9,0.3,23),"water","Water bottle")
    _spawn_pickup("StartWood",Vector3(-11,0.3,25),"wood","Salvaged wood")

func _spawn_pickup(node_name: String, pos: Vector3, kind: String, title: String) -> void:
    if collected_pickup_ids.has(node_name):
        return
    var pickup: AfterfallPickup = PICKUP_SCRIPT.new()
    pickup.name = node_name
    pickup.position = pos
    pickup.pickup_kind = kind
    pickup.display_name = title
    pickup.collected.connect(_on_pickup_collected)
    add_child(pickup)

func _build_extraction() -> void:
    extraction_zone = Area3D.new()
    extraction_zone.name = "ExtractionZone"
    extraction_zone.position = Vector3(0, 0.5, -55)
    extraction_zone.collision_layer = 0
    extraction_zone.collision_mask = 1
    var shape := CollisionShape3D.new()
    var cylinder := CylinderShape3D.new()
    cylinder.radius = 4.5
    cylinder.height = 2.5
    shape.shape = cylinder
    extraction_zone.add_child(shape)
    var beacon := MeshInstance3D.new()
    var cylinder_mesh := CylinderMesh.new()
    cylinder_mesh.top_radius = 0.22
    cylinder_mesh.bottom_radius = 0.22
    cylinder_mesh.height = 4.5
    beacon.mesh = cylinder_mesh
    beacon.position.y = 2.4
    var glow := StandardMaterial3D.new()
    glow.albedo_color = Color(0.12, 0.75, 0.48)
    glow.emission_enabled = true
    glow.emission = Color(0.08, 0.7, 0.36)
    glow.emission_energy_multiplier = 2.0
    beacon.material_override = glow
    extraction_zone.add_child(beacon)
    var marker := Label3D.new()
    marker.text = "EXTRACTION"
    marker.font_size = 48
    marker.outline_size = 8
    marker.modulate = Color(0.60, 1, 0.76)
    marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    marker.pixel_size = 0.014
    marker.position.y = 5.1
    extraction_zone.add_child(marker)
    var light := OmniLight3D.new()
    light.position.y = 2.0
    light.light_color = Color(0.24, 1.0, 0.60)
    light.light_energy = 1.1
    light.omni_range = 11.0
    extraction_zone.add_child(light)
    extraction_zone.body_entered.connect(_on_extraction_entered)
    add_child(extraction_zone)

func _panel(parent: Control, anchor: Vector2, offset: Vector2, extent: Vector2) -> PanelContainer:
    var panel := PanelContainer.new()
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(panel)
    panel.anchor_left = anchor.x
    panel.anchor_right = anchor.x
    panel.anchor_top = anchor.y
    panel.anchor_bottom = anchor.y
    panel.offset_left = offset.x
    panel.offset_top = offset.y
    panel.offset_right = offset.x + extent.x
    panel.offset_bottom = offset.y + extent.y
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.045, 0.058, 0.060, 0.88)
    style.border_color = Color(0.38, 0.47, 0.43, 0.70)
    style.set_border_width_all(1)
    style.border_width_left = 3
    style.content_margin_left = 18
    style.content_margin_right = 18
    style.content_margin_top = 12
    style.content_margin_bottom = 12
    style.set_corner_radius_all(4)
    panel.add_theme_stylebox_override("panel", style)
    return panel

func _label(parent: Node, value: String, size: int, color := Color(0.88, 0.92, 0.87)) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(label)
    return label

func _bar(parent: Node, fill_color: Color) -> ProgressBar:
    var bar := ProgressBar.new()
    bar.max_value = 100
    bar.show_percentage = false
    bar.custom_minimum_size = Vector2(0, 8)
    bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var bg := StyleBoxFlat.new()
    bg.bg_color = Color(0.18, 0.22, 0.22)
    var fill := StyleBoxFlat.new()
    fill.bg_color = fill_color
    bar.add_theme_stylebox_override("background", bg)
    bar.add_theme_stylebox_override("fill", fill)
    parent.add_child(bar)
    return bar

func _build_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var ui := Control.new()
    ui.name = "FieldHUD"
    ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(ui)
    ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var brief := _panel(ui, Vector2.ZERO, Vector2(26, 22), Vector2(365, 92))
    var brief_column := VBoxContainer.new()
    brief.add_child(brief_column)
    _label(brief_column, "A F T E R F A L L", 25)
    sector_label = _label(brief_column, "FRONTIER", 15, Color(0.63, 0.76, 0.69))
    clock_label = _label(brief_column, "", 15, Color(0.76,0.80,0.68))
    route_label = _label(brief_column, "", 16, Color(0.71, 0.83, 0.76))

    if AfterfallArt.missing_count() > 0:
        _label(brief_column, "[MISSING_ASSET] %d entries — see ASSET_PIPELINE.md" % AfterfallArt.missing_count(), 13, Color(1.0, 0.67, 0.39))

    var mission := _panel(ui, Vector2(1, 0), Vector2(-442, 22), Vector2(416, 116))
    var mission_column := VBoxContainer.new()
    mission.add_child(mission_column)
    _label(mission_column, "RECOVERY OBJECTIVE", 14, Color(0.73, 0.82, 0.63))
    objective_label = _label(mission_column, "", 20)
    objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

    var vitals := _panel(ui, Vector2(0, 1), Vector2(26, -269), Vector2(315, 243))
    var vitals_column := VBoxContainer.new()
    vitals_column.add_theme_constant_override("separation", 6)
    vitals.add_child(vitals_column)
    status_label = _label(vitals_column, "", 17)
    health_label = _label(vitals_column, "CONDITION", 13, Color(0.75, 0.82, 0.77))
    health_bar = _bar(vitals_column, Color(0.48, 0.76, 0.55))
    stamina_label = _label(vitals_column, "STAMINA", 13, Color(0.75, 0.82, 0.77))
    stamina_bar = _bar(vitals_column, Color(0.78, 0.68, 0.40))
    energy_label = _label(vitals_column,"ENERGY",13,Color(0.75,0.82,0.77))
    energy_bar = _bar(vitals_column,Color(0.78,0.53,0.31))
    hydration_label = _label(vitals_column,"HYDRATION",13,Color(0.75,0.82,0.77))
    hydration_bar = _bar(vitals_column,Color(0.38,0.65,0.79))

    var prompt := _panel(ui, Vector2(0.5, 1), Vector2(-250, -132), Vector2(500, 55))
    prompt_label = _label(prompt, "", 20)
    prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    prompt.visible = false

    var keys := _panel(ui, Vector2(1, 1), Vector2(-442, -126), Vector2(416, 100))
    var hint_column := VBoxContainer.new()
    keys.add_child(hint_column)
    _label(hint_column, "WASD move  •  Shift sprint  •  C crouch", 15)
    _label(hint_column, "Space jump  •  E collect  •  I inventory", 15, Color(0.73, 0.82, 0.77))
    _label(hint_column, "M map  •  V view  •  B camp  •  H rest", 15, Color(0.73,0.82,0.77))

    inventory_panel = _panel(ui, Vector2(0.5, 0.5), Vector2(-245, -218), Vector2(490, 436))
    inventory_panel.visible = false
    var inventory_column := VBoxContainer.new()
    inventory_column.add_theme_constant_override("separation", 12)
    inventory_panel.add_child(inventory_column)
    _label(inventory_column, "FIELD INVENTORY", 25)
    inventory_label = _label(inventory_column, "", 20)
    _label(inventory_column, "1 consume ration   /   2 drink water",16,Color(0.67,0.80,0.73))
    _label(inventory_column, "B pitch camp   /   H rest near camp",16,Color(0.67,0.80,0.73))
    _label(inventory_column, "I / Escape   Close inventory", 16, Color(0.67, 0.80, 0.73))

    var notice := _panel(ui,Vector2(0.5,0),Vector2(-275,22),Vector2(550,46))
    notice_label = _label(notice,"",18,Color(0.91,0.79,0.51))
    notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    notice.visible = false

    world_map = AfterfallFrontierMap.new()
    ui.add_child(world_map)
    world_map.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    world_map.offset_left = -350
    world_map.offset_right = 350
    world_map.offset_top = -360
    world_map.offset_bottom = 360
    world_map.visible = false

func _process(delta: float) -> void:
    if player == null or status_label == null:
        return
    world_minutes = fposmod(world_minutes+delta*0.8,1440.0)
    _world_tick += delta
    _autosave += delta
    _camp_cooldown = maxf(0.0,_camp_cooldown-delta)
    _notice_timer = maxf(0.0,_notice_timer-delta)
    notice_label.get_parent().visible = _notice_timer > 0.0
    if _world_tick >= 0.35:
        _world_tick = 0.0
        _update_world_clock()
        _discover_location()
    if _autosave >= 15.0:
        _autosave = 0.0
        if not failed:
            _save_progress()
    _refresh_hud()
    inventory_panel.visible = player.inventory_open and not failed
    if inventory_panel.visible:
        _refresh_inventory()
    world_map.visible = player.map_open and not failed
    _map_tick += delta
    if world_map.visible and _map_tick >= 0.2:
        _map_tick = 0.0
        world_map.world_position = player.global_position
        world_map.heading = player.rotation.y
        world_map.discovered = explored
        world_map.camp_position = camp_position
        world_map.queue_redraw()

func _physics_process(_delta: float) -> void:
    if player == null or prompt_label == null:
        return
    if _check_saved_position:
        _restore_wait_frames -= 1
        if _restore_wait_frames<=0:
            _check_saved_position = false
            _validate_restored_position()
    if _camp_request:
        _camp_request = false
        _try_build_camp()
    if _rest_request:
        _rest_request = false
        _try_rest()
    _nearest_pickup = _find_pickup() if not failed and not player.inventory_open and not player.map_open else null
    prompt_label.get_parent().visible = is_instance_valid(_nearest_pickup)
    if is_instance_valid(_nearest_pickup):
        prompt_label.text = "[ E ]   Collect " + _nearest_pickup.display_name

func _refresh_hud() -> void:
    if status_label == null or player == null:
        return
    status_label.text = "%s   /   %s" % ["FPS" if player.first_person else "TPS", "CROUCHED" if player.crouched else "STANDING"]
    health_bar.value = player.health
    stamina_bar.value = player.stamina
    health_label.text = "CONDITION   %d / 100" % int(player.health)
    stamina_label.text = "STAMINA   %d / 100" % int(player.stamina)
    energy_bar.value = player.energy
    hydration_bar.value = player.hydration
    energy_label.text = "ENERGY   %d / 100" % int(player.energy)
    hydration_label.text = "HYDRATION   %d / 100" % int(player.hydration)
    if extraction_zone != null:
        var offset := extraction_zone.global_position - player.global_position
        var local := player.global_basis.inverse() * offset
        var direction: String = "AHEAD" if local.z < 0 and absf(local.x) < absf(local.z) else ("BEHIND" if local.z > 0 and absf(local.x) < absf(local.z) else ("LEFT" if local.x < 0 else "RIGHT"))
        route_label.text = "EXTRACTION  %d m  /  %s" % [roundi(Vector2(offset.x, offset.z).length()), direction]
    if completed:
        objective_label.text = "Recovery complete
Explore the Frontier  •  R new run"
    elif failed:
        objective_label.text = "Survivor down
R to start a new run"
    elif Time.get_ticks_msec() < extraction_locked_until:
        objective_label.text = "Extraction locked
%d more caches required" % maxi(0, supply_goal - player.supplies)
    elif player.supplies >= supply_goal:
        objective_label.text = "All caches secured
Reach the green extraction beacon"
    else:
        objective_label.text = "Recover supply caches   %d / %d
Then reach extraction" % [player.supplies, supply_goal]

func _refresh_inventory() -> void:
    if inventory_label == null or player == null:
        return
    inventory_label.text = "Supply caches       %d / %d
Condition              %d / 100
Stamina                 %d / 100
Scrap                     %d" % [player.supplies, supply_goal, int(player.health), int(player.stamina), player.scrap]

func _validate_restored_position() -> void:
    # Older saves may be standing where a newly imported building now exists.
    # Retain inventory and objective state; move only an invalid saved position.
    var pos := player.global_position
    var capsule := CapsuleShape3D.new()
    # Exclude the floor contact tolerance of the large concave terrain from
    # the clearance test. The upper body must still be clear of solid props.
    capsule.height = 1.60
    capsule.radius = 0.38
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = capsule
    query.transform = Transform3D(Basis.IDENTITY, pos + Vector3.UP * 1.04)
    query.collision_mask = AfterfallArt.WORLD_LAYER
    query.exclude = [player.get_rid()]
    if not pos.is_finite() or absf(pos.x) > AfterfallFrontier.HALF-1.0 or absf(pos.z) > AfterfallFrontier.HALF-1.0 or pos.y < -12.0 or pos.y > 65.0:
        player.global_position = Vector3(0, 1, 17)
        player.velocity = Vector3.ZERO
    elif not player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
        player.global_position = Vector3(0, 1, 17)
        player.velocity = Vector3.ZERO

func _find_pickup() -> Area3D:
    var nearest: Area3D
    var nearest_distance := INF
    for area in player.interact_area.get_overlapping_areas():
        if area is AfterfallPickup and not area.is_collected:
            var distance := player.global_position.distance_to(area.global_position)
            var ray := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP * 0.7,
                area.global_position + Vector3.UP * 0.3, AfterfallArt.WORLD_LAYER)
            if distance < nearest_distance and player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
                nearest = area
                nearest_distance = distance
    return nearest

func _on_interact_requested() -> void:
    if player == null or failed or player.inventory_open or player.map_open:
        return
    if is_instance_valid(_nearest_pickup):
        _nearest_pickup.interact(player)
        _nearest_pickup = null
        _refresh_hud()

func _unhandled_input(event: InputEvent) -> void:
    if (failed or completed) and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
        AfterfallSaveManager.delete_run()
        get_tree().reload_current_scene()

func _on_pickup_collected(pickup_id: String, _kind: String) -> void:
    if not collected_pickup_ids.has(pickup_id):
        collected_pickup_ids.append(pickup_id)
    _save_progress()

func _save_progress() -> void:
    if player == null:
        return
    AfterfallSaveManager.save_run({
        "position": [player.global_position.x, player.global_position.y, player.global_position.z],
        "health": player.health,
        "stamina": player.stamina,
        "supplies": player.supplies,
        "scrap": player.scrap,
        "wood": player.wood,
        "rations": player.rations,
        "water": player.water,
        "energy": player.energy,
        "hydration": player.hydration,
        "explored": explored,
        "world_minutes": world_minutes,
        "camp_cooldown": _camp_cooldown,
        "camp_position": [camp_position.x,camp_position.y,camp_position.z] if camp_position is Vector3 else null,
        "collected_pickup_ids": collected_pickup_ids,
        "completed": completed
    })

func _on_extraction_entered(body: Node3D) -> void:
    if body != player or completed or failed:
        return
    if player.supplies >= supply_goal:
        completed = true
        _save_progress()
        _refresh_hud()
    else:
        extraction_locked_until = Time.get_ticks_msec() + 3000
        _refresh_hud()

func _on_player_died() -> void:
    failed = true
    _refresh_hud()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _update_world_clock() -> void:
    var hour := int(world_minutes/60.0)
    var minute := int(world_minutes)%60
    clock_label.text = "%02d:%02d   /   LOCAL TIME" % [hour,minute]
    # A complete day takes 30 real minutes. Use compatibility-renderer lighting.
    var solar := sin((world_minutes-360.0)/1440.0*TAU)
    var day := smoothstep(-0.10,0.56,solar)
    var sun := district.get_node("Sun") as DirectionalLight3D
    var environment := (district.get_node("WorldEnvironment") as WorldEnvironment).environment
    sun.rotation_degrees.x = -maxf(7.0,solar*67.0)
    sun.rotation_degrees.y = -42.0+(world_minutes-570.0)*0.12
    sun.light_energy = lerpf(0.04,0.58,day)
    sun.light_color = Color(0.45,0.55,0.72).lerp(Color(0.80,0.86,0.91),day)
    environment.ambient_light_energy = lerpf(0.15,0.65,day)
    environment.background_energy_multiplier = lerpf(0.17,1.0,day)
    environment.fog_light_color = Color(0.09,0.13,0.20).lerp(Color(0.45,0.49,0.51),day)

func _discover_location() -> void:
    var location := AfterfallFrontier.nearest_location(Vector2(player.global_position.x,player.global_position.z))
    sector_label.text = location.to_upper() + "   /   %d OF 7" % explored.size()
    if location != "The Backcountry" and not explored.has(location):
        explored.append(location)
        _notify("Discovered: "+location)
        _save_progress()

func _notify(message: String) -> void:
    if notice_label != null:
        notice_label.text = message
        _notice_timer = 4.0

func _try_build_camp() -> bool:
    if failed or player.inventory_open or player.map_open:
        return false
    if camp_position is Vector3:
        _notify("You already have a camp. Marked on your map.")
        return false
    if player.wood < 2 or player.scrap < 1:
        _notify("Camp requires 2 wood and 1 scrap.")
        return false
    var proposed := player.global_position-player.global_basis.z*5.5
    if maxf(absf(proposed.x),absf(proposed.z)) > 290 or AfterfallFrontier.distance_to_road(Vector2(proposed.x,proposed.z))<8.0:
        _notify("Find open ground away from the road.")
        return false
    var space := player.get_world_3d().direct_space_state
    var ray := PhysicsRayQueryParameters3D.create(proposed+Vector3.UP*5.0,proposed-Vector3.UP*8.0,AfterfallArt.WORLD_LAYER)
    var hit := space.intersect_ray(ray)
    if hit.is_empty() or (hit.normal as Vector3).y < 0.88:
        _notify("Find flatter ground for your camp.")
        return false
    var ground: Vector3 = hit.position
    if absf(ground.y-AfterfallFrontier.height_at(ground.x,ground.z))>0.55:
        _notify("Place your camp on natural ground.")
        return false
    var box := BoxShape3D.new()
    box.size = Vector3(5.4,2.6,5.4)
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = box
    query.transform = Transform3D(Basis.IDENTITY,ground+Vector3.UP*1.65)
    query.collision_mask = AfterfallArt.WORLD_LAYER|1
    query.exclude = [player.get_rid()]
    if not space.intersect_shape(query,1).is_empty():
        _notify("There is not enough clear space here.")
        return false
    player.wood-=2
    player.scrap-=1
    camp_position = ground
    _spawn_camp(ground)
    _notify("Camp pitched. H to rest here.")
    player.inventory_changed.emit()
    _save_progress()
    return true

func _spawn_camp(pos: Vector3) -> void:
    var camp := Node3D.new()
    camp.name = "SurvivorCamp"
    add_child(camp)
    camp.position = pos
    AfterfallArt.instance(camp,"survival/tent-canvas",Vector3(-1.2,0,0),Vector3(3.6,2.2,3.3),0,Color(0.79,0.79,0.66))
    AfterfallArt.instance(camp,"survival/bedroll",Vector3(-1.2,0.05,0),Vector3(0.8,0.2,1.8),0,Color(0.76,0.78,0.68))
    AfterfallArt.instance(camp,"survival/campfire-pit",Vector3(1.65,0,0.6),Vector3(1.1,0.4,1.1),0,Color(0.75,0.75,0.66))

func _try_rest() -> bool:
    if not camp_position is Vector3 or player.global_position.distance_to(camp_position)>5.5:
        _notify("Rest at your own camp.")
        return false
    if _camp_cooldown>0.0:
        _notify("Camp rest is recharging.")
        return false
    for node in get_children():
        if node is AfterfallInfected and player.global_position.distance_to(node.global_position)<12.0:
            _notify("Infected nearby. Move to safety.")
            return false
    player.stamina=100.0
    player.health=minf(100.0,player.health+10.0)
    _camp_cooldown=40.0
    _notify("Rested at camp.")
    _save_progress()
    return true

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(player) and not failed:
        _save_progress()
