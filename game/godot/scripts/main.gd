extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const INFECTED_SCRIPT = preload("res://scripts/infected.gd")
const PICKUP_SCRIPT = preload("res://scripts/pickup.gd")

var player: AfterfallPlayer
var hud: CanvasLayer
var status_label: Label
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
    _build_environment()
    _build_greybox_district()
    _build_player()
    _build_infected()
    _build_pickups()
    _build_extraction()
    _build_hud()
    _refresh_hud()

func _build_environment() -> void:
    var world_env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color(0.075, 0.085, 0.09)
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.47, 0.49, 0.46)
    environment.ambient_light_energy = 0.65
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    world_env.environment = environment
    add_child(world_env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
    sun.light_energy = 0.8
    sun.shadow_enabled = true
    add_child(sun)

func _build_greybox_district() -> void:
    _add_static_box("DistrictGround", Vector3(0, -0.6, -10), Vector3(120, 1.0, 130), Color(0.22, 0.23, 0.22))
    _add_static_box("Road", Vector3(0, -0.04, -8), Vector3(12, 0.12, 105), Color(0.13, 0.14, 0.14))
    for i in range(10):
        var x := -48.0 + float(i) * 10.5
        _add_static_box("RoadMark_%02d" % i, Vector3(x, 0.03, -10), Vector3(0.16, 0.04, 88), Color(0.48, 0.43, 0.3))

    # Greybox-only multi-level ruin layout. This is a temporary blockout, not a sourced asset.
    var ruin := Node3D.new()
    ruin.name = "POI_RuinBlockA_Greybox"
    add_child(ruin)
    _add_static_box("RuinBase", Vector3(-18, -0.1, -18), Vector3(19, 0.2, 18), Color(0.31, 0.31, 0.29), ruin)
    for floor_index in range(3):
        var y := 3.1 * float(floor_index + 1)
        _add_static_box("FloorSlab_%d" % floor_index, Vector3(-18, y, -18), Vector3(18, 0.35, 17), Color(0.38, 0.38, 0.35), ruin)
        for col_x in [-26.0, -18.0, -10.0]:
            for col_z in [-24.0, -12.0]:
                _add_static_box("Column_%d_%d_%d" % [floor_index, int(col_x), int(col_z)], Vector3(col_x, y - 1.55, col_z), Vector3(0.65, 2.8, 0.65), Color(0.35, 0.35, 0.33), ruin)
    _add_static_box("BrokenWall_A", Vector3(-27.0, 1.6, -18.0), Vector3(0.45, 3.2, 11.0), Color(0.35, 0.34, 0.31), ruin)
    _add_static_box("BrokenWall_B", Vector3(-9.0, 1.6, -22.0), Vector3(0.45, 3.2, 9.0), Color(0.35, 0.34, 0.31), ruin)
    _add_static_box("Rubble_01", Vector3(-29.0, 0.35, -7.0), Vector3(3.8, 0.7, 2.4), Color(0.4, 0.38, 0.34), ruin)
    _add_static_box("Rubble_02", Vector3(-7.0, 0.22, -28.0), Vector3(4.2, 0.45, 2.0), Color(0.4, 0.38, 0.34), ruin)

    for i in range(7):
        var height := 2.5 + float((i * 7) % 4) * 1.4
        var x := -50.0 + float(i) * 16.0
        _add_static_box("DistantBlock_%02d" % i, Vector3(x, height * 0.5, -52.0), Vector3(8.0, height, 7.0), Color(0.25, 0.26, 0.25))

func _add_static_box(node_name: String, pos: Vector3, size: Vector3, tint: Color, parent: Node = self) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = node_name
    body.position = pos
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.roughness = 1.0
    mesh_instance.material_override = material
    body.add_child(mesh_instance)
    var collision := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    collision.shape = box
    body.add_child(collision)
    parent.add_child(body)
    return body

func _build_player() -> void:
    player = PLAYER_SCRIPT.new()
    player.name = "Survivor"
    player.position = Vector3(0, 1.0, 17.0)
    player.stats_changed.connect(_refresh_hud)
    player.inventory_changed.connect(_refresh_inventory)
    player.interact_requested.connect(_on_interact_requested)
    player.player_died.connect(_on_player_died)
    add_child(player)
    if not save_data.is_empty():
        player.health = clampf(float(save_data.get("health", 100.0)), 0.0, 100.0)
        player.stamina = clampf(float(save_data.get("stamina", 100.0)), 0.0, 100.0)
        player.supplies = maxi(0, int(save_data.get("supplies", 0)))
        player.scrap = maxi(0, int(save_data.get("scrap", 0)))
        var saved_position: Variant = save_data.get("position", null)
        if saved_position is Array and saved_position.size() == 3:
            player.position = Vector3(float(saved_position[0]), float(saved_position[1]), float(saved_position[2]))
    player.stats_changed.emit()
    player.inventory_changed.emit()

func _build_infected() -> void:
    var positions := [Vector3(-9, 1, -2), Vector3(11, 1, -17), Vector3(-31, 1, -22), Vector3(17, 1, -42)]
    for i in range(positions.size()):
        var infected: AfterfallInfected = INFECTED_SCRIPT.new()
        infected.name = "Infected_%02d" % (i + 1)
        infected.position = positions[i]
        infected.target = player
        add_child(infected)

func _build_pickups() -> void:
    _spawn_pickup("SupplyCache_01", Vector3(6, 0.3, 5), "supply", "Medical crate")
    _spawn_pickup("SupplyCache_02", Vector3(-21, 0.3, -10), "supply", "Field supplies")
    _spawn_pickup("SupplyCache_03", Vector3(18, 0.3, -31), "supply", "Ration cache")
    _spawn_pickup("Medical_01", Vector3(2, 0.3, -16), "medical", "Medical supplies")
    _spawn_pickup("Scrap_01", Vector3(-12, 0.3, 8), "scrap", "Scrap")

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
    extraction_zone.body_entered.connect(_on_extraction_entered)
    add_child(extraction_zone)

func _build_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var top := PanelContainer.new()
    top.position = Vector2(22, 18)
    top.custom_minimum_size = Vector2(390, 104)
    hud.add_child(top)
    var column := VBoxContainer.new()
    top.add_child(column)
    status_label = Label.new()
    status_label.add_theme_font_size_override("font_size", 17)
    column.add_child(status_label)
    objective_label = Label.new()
    objective_label.add_theme_font_size_override("font_size", 15)
    column.add_child(objective_label)

    var controls := Label.new()
    controls.text = "WASD move  |  Mouse look  |  Shift sprint  |  C crouch  |  E interact  |  I inventory  |  Space jump"
    controls.position = Vector2(22, 846)
    controls.add_theme_font_size_override("font_size", 14)
    hud.add_child(controls)

    var crosshair := Label.new()
    crosshair.text = "+"
    crosshair.position = Vector2(795, 432)
    crosshair.add_theme_font_size_override("font_size", 24)
    hud.add_child(crosshair)

    inventory_panel = PanelContainer.new()
    inventory_panel.position = Vector2(1110, 20)
    inventory_panel.custom_minimum_size = Vector2(450, 160)
    inventory_panel.visible = false
    hud.add_child(inventory_panel)
    inventory_label = Label.new()
    inventory_label.add_theme_font_size_override("font_size", 17)
    inventory_panel.add_child(inventory_label)

    var notice := Label.new()
    notice.name = "FooterNotice"
    notice.text = "AFTERFALL  |  ASHEN DISTRICT  |  GREYBOX CLIENT BUILD"
    notice.position = Vector2(22, 810)
    notice.add_theme_font_size_override("font_size", 12)
    hud.add_child(notice)

func _process(_delta: float) -> void:
    if player == null:
        return
    _refresh_hud()
    inventory_panel.visible = player.inventory_open

func _refresh_hud() -> void:
    if status_label == null or player == null:
        return
    status_label.text = "CONDITION  %d   |   STAMINA  %d   |   SUPPLIES  %d/%d" % [int(player.health), int(player.stamina), player.supplies, supply_goal]
    if completed:
        objective_label.text = "OBJECTIVE COMPLETE — EXTRACTION SUCCESSFUL"
    elif failed:
        objective_label.text = "SURVIVOR DOWN — RESTART THE RUN"
    else:
        objective_label.text = "OBJECTIVE  Recover %d supply caches, then reach the green extraction beacon." % (supply_goal - player.supplies)

func _refresh_inventory() -> void:
    if inventory_label == null or player == null:
        return
    inventory_label.text = "FIELD INVENTORY\n\nSupply caches: %d\nMedical condition: %d / 100\nScrap: %d\n\nPress I or Escape to close." % [player.supplies, int(player.health), player.scrap]

func _on_interact_requested() -> void:
    if player == null or failed or completed:
        return
    var areas := player.interact_area.get_overlapping_areas()
    var nearest: Area3D
    var nearest_distance := 999.0
    for area in areas:
        if area.has_method("interact"):
            var distance := player.global_position.distance_to(area.global_position)
            if distance < nearest_distance:
                nearest = area
                nearest_distance = distance
    if nearest != null:
        nearest.interact(player)
        _refresh_hud()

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
        objective_label.text = "EXTRACTION LOCKED — %d more caches required." % (supply_goal - player.supplies)

func _on_player_died() -> void:
    failed = true
    _refresh_hud()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
