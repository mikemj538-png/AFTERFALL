extends PanelContainer

signal take_requested(item: AfterfallPickup)
signal consume_requested(kind: String)
signal close_requested

const INK := Color("e9e6dc")
const MUTED := Color("a9ada3")
const ACCENT := Color("d8b378")
const LINE := Color("51584f")
const ITEM_DEFS := [
    ["food", "Field ration", "CONSUMABLE", "food/ration"],
    ["water", "Water bottle", "CONSUMABLE", "survival/bottle-large"],
    ["wood", "Salvaged wood", "MATERIAL", "survival/resource-wood"],
    ["scrap", "Metal scrap", "MATERIAL", "survival/resource-planks"],
    ["supply", "Recovery cache", "OBJECTIVE", "survival/box-large"],
]
var _nearby: VBoxContainer
var _nearby_heading: Label
var _pack_heading: Label
var _counts: Dictionary = {}
var _tiles: Dictionary = {}
var _selection := "food"
var _highlighted := ""
var _selected_name: Label
var _selected_info: Label
var _use: Button
var _character_view: SubViewport
var _preview_holder: SubViewportContainer
var _preview_animation: AnimationPlayer
var _outfit: Label
var _last_nearby: Array = []
var _vitals: Label
var _thumbs: Array[SubViewport] = []
var _built := false

static func style(bg: Color, border := LINE, inset := 12) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = bg
    s.border_color = border
    s.set_border_width_all(1)
    s.content_margin_left = inset
    s.content_margin_right = inset
    s.content_margin_top = inset
    s.content_margin_bottom = inset
    return s

func _text(parent: Node, value: String, font_size := 18, color := INK) -> Label:
    var l := Label.new()
    l.text = value
    l.add_theme_font_size_override("font_size", font_size)
    l.add_theme_color_override("font_color", color)
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(l)
    return l

func _column(parent: Node, separation := 12) -> VBoxContainer:
    var v := VBoxContainer.new()
    v.add_theme_constant_override("separation", separation)
    parent.add_child(v)
    return v

func _row(parent: Node, separation := 12) -> HBoxContainer:
    var r := HBoxContainer.new()
    r.add_theme_constant_override("separation", separation)
    parent.add_child(r)
    return r

func _button(parent: Node, label: String) -> Button:
    var b := Button.new()
    b.text = label
    b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override("font_size", 16)
    b.add_theme_color_override("font_color", INK)
    b.add_theme_color_override("font_hover_color", ACCENT)
    b.add_theme_stylebox_override("normal", style(Color("30352f"), LINE, 10))
    b.add_theme_stylebox_override("hover", style(Color("42473b"), ACCENT, 10))
    b.add_theme_stylebox_override("pressed", style(Color("4c493a"), ACCENT, 10))
    b.add_theme_stylebox_override("disabled", style(Color("242824"), Color("3c413b"), 10))
    parent.add_child(b)
    return b

func _section(parent: Node, width: float, stretch := false) -> VBoxContainer:
    var panel := PanelContainer.new()
    panel.custom_minimum_size.x = width
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL if stretch else Control.SIZE_FILL
    panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    panel.add_theme_stylebox_override("panel", style(Color(0.095, 0.11, 0.10, 0.95), LINE, 16))
    parent.add_child(panel)
    return _column(panel)

func _ready() -> void:
    add_theme_stylebox_override("panel", style(Color(0.035, 0.045, 0.04, 0.96), Color("343a33"), 22))
    mouse_filter = Control.MOUSE_FILTER_STOP
    var main := _column(self, 18)
    var heading := _row(main, 16)
    var title := _column(heading, 3)
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _text(title, "AFTERFALL  /  FIELD KIT", 14, ACCENT)
    _text(title, "Survivor inventory", 34)
    _vitals = _text(heading, "", 16, MUTED)
    _vitals.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    var close := _button(heading, "Close  [ I / ESC ]")
    close.pressed.connect(func(): close_requested.emit())
    var columns := _row(main, 18)
    columns.size_flags_vertical = Control.SIZE_EXPAND_FILL

    var vicinity := _section(columns, 340)
    _text(vicinity, "NEARBY", 22)
    _nearby_heading = _text(vicinity, "Scanning reachable items…", 15, MUTED)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    vicinity.add_child(scroll)
    _nearby = _column(scroll, 8)
    _nearby.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _text(vicinity, "Select an item to collect it.", 14, MUTED)

    var survivor := _section(columns, 320, true)
    _text(survivor, "SURVIVOR", 22)
    var subtitle := _text(survivor, "Current outfit  /  live model preview", 15, MUTED)
    subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _preview_holder = SubViewportContainer.new()
    _preview_holder.stretch = true
    _preview_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _preview_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _preview_holder.custom_minimum_size = Vector2(220, 300)
    _preview_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
    survivor.add_child(_preview_holder)
    _outfit = _text(survivor, "OUTFIT  /  Fixed model", 15, MUTED)
    _outfit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

    var pack := _section(columns, 420)
    _text(pack, "BACKPACK", 22)
    _pack_heading = _text(pack, "", 15, MUTED)
    var grid := GridContainer.new()
    grid.columns = 2
    grid.add_theme_constant_override("h_separation", 8)
    grid.add_theme_constant_override("v_separation", 8)
    pack.add_child(grid)
    for row in ITEM_DEFS:
        _make_tile(grid, row)
    var spacer := Control.new()
    spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
    pack.add_child(spacer)
    var inspect := PanelContainer.new()
    inspect.add_theme_stylebox_override("panel", style(Color("202620"), LINE, 12))
    pack.add_child(inspect)
    var detail := _column(inspect, 8)
    _selected_name = _text(detail, "", 22, ACCENT)
    _selected_info = _text(detail, "", 15, MUTED)
    _selected_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _use = _button(detail, "Use selected")
    _use.pressed.connect(func(): consume_requested.emit(_selection))
    var footer := _row(main)
    var hint := _text(footer, "1  Eat ration     2  Drink water     M  Map", 16, MUTED)
    hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _text(footer, "Live session — surroundings stay active", 15, MUTED)
    _built = true

func _make_tile(grid: GridContainer, row: Array) -> void:
    var key: String = row[0]
    var button := _button(grid, "")
    button.custom_minimum_size = Vector2(170, 124)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.tooltip_text = row[1]
    button.pressed.connect(func(): _selection = key; _refresh_selection())
    var interior := VBoxContainer.new()
    interior.mouse_filter = Control.MOUSE_FILTER_IGNORE
    button.add_child(interior)
    interior.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    interior.offset_left = 10
    interior.offset_right = -10
    interior.offset_top = 8
    interior.offset_bottom = -8
    interior.add_theme_constant_override("separation", 3)
    var top := _row(interior, 4)
    top.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var category := _text(top, row[2], 11, MUTED)
    category.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var count := _text(top, "×0", 18, ACCENT)
    # Render authentic downloaded models when available; no invented item art.
    var picture := TextureRect.new()
    picture.custom_minimum_size = Vector2(0, 57)
    picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
    picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    interior.add_child(picture)
    var title := _text(interior, row[1], 15)
    title.clip_text = true
    _tiles[key] = {"button":button,"count":count,"picture":picture,"asset":row[3]}

func _viewport(size: Vector2i) -> SubViewport:
    var viewport := SubViewport.new()
    viewport.size = size
    viewport.own_world_3d = true
    viewport.transparent_bg = true
    viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
    viewport.msaa_3d = Viewport.MSAA_DISABLED
    return viewport

func _studio(viewport: SubViewport) -> Node3D:
    var stage := Node3D.new()
    viewport.add_child(stage)
    var environment := WorldEnvironment.new()
    environment.environment = Environment.new()
    environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.environment.ambient_light_color = Color("b6bbc4")
    environment.environment.ambient_light_energy = 0.78
    stage.add_child(environment)
    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-40, -25, 0)
    light.light_energy = 1.2
    stage.add_child(light)
    var fill := DirectionalLight3D.new()
    fill.rotation_degrees = Vector3(-20, 145, 0)
    fill.light_energy = 0.45
    stage.add_child(fill)
    return stage

func _init_preview() -> void:
    if _character_view != null:
        return
    _character_view = _viewport(Vector2i(380, 520))
    _preview_holder.add_child(_character_view)
    var stage := _studio(_character_view)
    var model := AfterfallArt.character(stage, "character-male-c", Color.WHITE)
    var worn: PackedStringArray = []
    var present: Dictionary = {}
    for mesh in model.find_children("*", "MeshInstance3D", true, false):
        present[String(mesh.name).to_lower()] = true
    for piece in [["jacket","Jacket"],["jeans","Jeans"],["gloves","Gloves"],["shoes","Boots"],["backpack","Backpack"]]:
        if present.has(piece[0]):
            worn.append(piece[1])
    _outfit.text = "OUTFIT  /  Fixed gear\n" + ("  ·  ".join(worn) if not worn.is_empty() else "No separate clothing slots available")
    _preview_animation = AfterfallArt.animator(model)
    AfterfallArt.animate(_preview_animation, "idle")
    model.rotation.y += deg_to_rad(-12)
    var camera := Camera3D.new()
    stage.add_child(camera)
    camera.position = Vector3(0.0, 1.05, 3.4)
    camera.look_at(Vector3(0, 0.94, 0))
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 2.12
    camera.current = true
    for row in ITEM_DEFS:
        var tile: Dictionary = _tiles[row[0]]
        var packed := AfterfallArt._scene(row[3])
        if packed == null:
            continue
        var thumb := _viewport(Vector2i(150, 85))
        add_child(thumb)
        var thumb_stage := _studio(thumb)
        AfterfallArt.instance(thumb_stage, row[3], Vector3.ZERO, Vector3(1.0, 0.85, 1.0), 0.25)
        var cam := Camera3D.new()
        thumb_stage.add_child(cam)
        cam.position = Vector3(1.8, 1.55, 2.4)
        cam.look_at(Vector3(0, 0.35, 0))
        cam.projection = Camera3D.PROJECTION_ORTHOGONAL
        cam.size = 1.26
        cam.current = true
        tile.picture.texture = thumb.get_texture()
        _thumbs.append(thumb)

func set_open(open: bool) -> void:
    if visible == open:
        return
    visible = open
    if open:
        _init_preview()
        _character_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
        if _preview_animation != null:
            _preview_animation.active = true
        for thumb in _thumbs:
            thumb.render_target_update_mode = SubViewport.UPDATE_ONCE
    elif _character_view != null:
        _character_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
        if _preview_animation != null:
            _preview_animation.active = false

func refresh(player: AfterfallPlayer, nearby: Array, goal: int) -> void:
    if not _built:
        return
    _counts = {"food":player.rations,"water":player.water,"wood":player.wood,"scrap":player.scrap,"supply":player.supplies}
    _vitals.text = "Condition %d%%   /   Energy %d%%   /   Water %d%%" % [int(player.health),int(player.energy),int(player.hydration)]
    _pack_heading.text = "%d items  /  Recovery %d of %d" % [player.rations+player.water+player.wood+player.scrap+player.supplies,player.supplies,goal]
    for key in _tiles:
        _tiles[key].count.text = "×%d" % _counts[key]
    _refresh_selection()
    var ids: Array = []
    for item in nearby:
        if is_instance_valid(item) and not item.is_collected:
            ids.append(item.get_instance_id())
    if ids == _last_nearby and _nearby.get_child_count() > 0:
        return
    _last_nearby = ids
    for child in _nearby.get_children():
        _nearby.remove_child(child)
        child.queue_free()
    _nearby_heading.text = "%d reachable" % ids.size()
    if ids.is_empty():
        _text(_nearby, "No items within reach.", 16, MUTED)
    else:
        for item in nearby:
            if not is_instance_valid(item) or item.is_collected:
                continue
            var button := _button(_nearby, item.display_name + "    /    TAKE")
            button.alignment = HORIZONTAL_ALIGNMENT_LEFT
            button.pressed.connect(func():
                if is_instance_valid(item): take_requested.emit(item))

func _refresh_selection() -> void:
    if _counts.is_empty():
        return
    for row in ITEM_DEFS:
        var key: String = row[0]
        var button: Button = _tiles[key].button
        var selected := key == _selection
        if _highlighted != _selection:
            button.add_theme_stylebox_override("normal", style(Color("353b31") if selected else Color("232923"), ACCENT if selected else LINE, 8))
        if not selected:
            continue
        _selected_name.text = row[1] + "  ×%d" % _counts[key]
        var usable := key == "food" or key == "water"
        _selected_info.text = "Consume to restore in-game energy." if key == "food" else ("Drink to restore in-game hydration." if key == "water" else ("Secured for the recovery objective." if key == "supply" else "Used to construct a field camp."))
        _use.text = "Eat ration" if key == "food" else ("Drink water" if key == "water" else "Stored in backpack")
        _use.disabled = not usable or int(_counts[key]) <= 0
    _highlighted = _selection
