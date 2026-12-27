extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const INFECTED_SCRIPT = preload("res://scripts/infected.gd")
const PICKUP_SCRIPT = preload("res://scripts/pickup.gd")

var player: AfterfallPlayer
var hud: CanvasLayer
var status_label: Label
var health_bar: ProgressBar
var health_label: Label
var stamina_label: Label
var _check_saved_position := false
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
    var district := AfterfallDistrict.new()
    district.name = "AshenDistrict"
    add_child(district)
    _build_player()
    _build_infected()
    _build_pickups()
    _build_extraction()
    _build_hud()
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
    add_child(player)
    if not save_data.is_empty():
        player.health = clampf(float(save_data.get("health", 100.0)), 0.0, 100.0)
        player.stamina = clampf(float(save_data.get("stamina", 100.0)), 0.0, 100.0)
        player.supplies = maxi(0, int(save_data.get("supplies", 0)))
        player.scrap = maxi(0, int(save_data.get("scrap", 0)))
        var saved_position: Variant = save_data.get("position", null)
        if saved_position is Array and saved_position.size() == 3:
            player.position = Vector3(float(saved_position[0]), float(saved_position[1]), float(saved_position[2]))
            _check_saved_position = true
    player.stats_changed.emit()
    player.inventory_changed.emit()

func _build_infected() -> void:
    var positions := [Vector3(-9, 1, -2), Vector3(11, 1, -17), Vector3(-31, 1, -22), Vector3(17, 1, -42)]
    for i in range(positions.size()):
        var infected: AfterfallInfected = INFECTED_SCRIPT.new()
        infected.name = "Infected_%02d" % (i + 1)
        infected.position = positions[i]
        infected.target = player
        infected.variant = "character-male-a" if i % 2 == 0 else "character-male-d"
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
    _label(brief_column, "ASHEN DISTRICT  /  FIELD RUN", 15, Color(0.63, 0.76, 0.69))
    route_label = _label(brief_column, "", 16, Color(0.71, 0.83, 0.76))

    var mission := _panel(ui, Vector2(1, 0), Vector2(-442, 22), Vector2(416, 116))
    var mission_column := VBoxContainer.new()
    mission.add_child(mission_column)
    _label(mission_column, "RECOVERY OBJECTIVE", 14, Color(0.73, 0.82, 0.63))
    objective_label = _label(mission_column, "", 20)
    objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

    var vitals := _panel(ui, Vector2(0, 1), Vector2(26, -188), Vector2(315, 162))
    var vitals_column := VBoxContainer.new()
    vitals_column.add_theme_constant_override("separation", 6)
    vitals.add_child(vitals_column)
    status_label = _label(vitals_column, "", 17)
    health_label = _label(vitals_column, "CONDITION", 13, Color(0.75, 0.82, 0.77))
    health_bar = _bar(vitals_column, Color(0.48, 0.76, 0.55))
    stamina_label = _label(vitals_column, "STAMINA", 13, Color(0.75, 0.82, 0.77))
    stamina_bar = _bar(vitals_column, Color(0.78, 0.68, 0.40))

    var prompt := _panel(ui, Vector2(0.5, 1), Vector2(-250, -132), Vector2(500, 55))
    prompt_label = _label(prompt, "", 20)
    prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    prompt.visible = false

    var keys := _panel(ui, Vector2(1, 1), Vector2(-442, -94), Vector2(416, 68))
    var hint_column := VBoxContainer.new()
    keys.add_child(hint_column)
    _label(hint_column, "WASD move  •  Shift sprint  •  C crouch", 15)
    _label(hint_column, "Space jump  •  E collect  •  I inventory", 15, Color(0.73, 0.82, 0.77))

    inventory_panel = _panel(ui, Vector2(0.5, 0.5), Vector2(-230, -150), Vector2(460, 300))
    inventory_panel.visible = false
    var inventory_column := VBoxContainer.new()
    inventory_column.add_theme_constant_override("separation", 12)
    inventory_panel.add_child(inventory_column)
    _label(inventory_column, "FIELD INVENTORY", 25)
    inventory_label = _label(inventory_column, "", 20)
    _label(inventory_column, "I / Escape   Close inventory", 16, Color(0.67, 0.80, 0.73))

func _process(_delta: float) -> void:
    if player == null or status_label == null:
        return
    _refresh_hud()
    inventory_panel.visible = player.inventory_open and not failed
    if inventory_panel.visible:
        _refresh_inventory()

func _physics_process(_delta: float) -> void:
    if player == null or prompt_label == null:
        return
    if _check_saved_position:
        _check_saved_position = false
        _validate_restored_position()
    _nearest_pickup = _find_pickup() if not failed and not completed and not player.inventory_open else null
    prompt_label.get_parent().visible = is_instance_valid(_nearest_pickup)
    if is_instance_valid(_nearest_pickup):
        prompt_label.text = "[ E ]   Collect " + _nearest_pickup.display_name

func _refresh_hud() -> void:
    if status_label == null or player == null:
        return
    status_label.text = "%d / %d   CACHES   •   %s" % [player.supplies, supply_goal, "CROUCHED" if player.crouched else "STANDING"]
    health_bar.value = player.health
    stamina_bar.value = player.stamina
    health_label.text = "CONDITION   %d / 100" % int(player.health)
    stamina_label.text = "STAMINA   %d / 100" % int(player.stamina)
    if extraction_zone != null:
        var offset := extraction_zone.global_position - player.global_position
        var local := player.global_basis.inverse() * offset
        var direction: String = "AHEAD" if local.z < 0 and absf(local.x) < absf(local.z) else ("BEHIND" if local.z > 0 and absf(local.x) < absf(local.z) else ("LEFT" if local.x < 0 else "RIGHT"))
        route_label.text = "EXTRACTION  %d m  /  %s" % [roundi(Vector2(offset.x, offset.z).length()), direction]
    if completed:
        objective_label.text = "Extraction successful
Run complete  •  R to restart"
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
    capsule.height = 1.8
    capsule.radius = 0.38
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = capsule
    query.transform = Transform3D(Basis.IDENTITY, pos + Vector3.UP * 0.96)
    query.collision_mask = AfterfallArt.WORLD_LAYER
    query.exclude = [player.get_rid()]
    if not pos.is_finite() or absf(pos.x) > 59.0 or pos.z < -74.0 or pos.z > 54.0 or pos.y < -0.15 or pos.y > 24.0:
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
    if player == null or failed or completed or player.inventory_open:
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
