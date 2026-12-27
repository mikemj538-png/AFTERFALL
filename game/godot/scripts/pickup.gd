extends Area3D
class_name AfterfallPickup

@export_enum("supply", "medical", "scrap", "wood", "food", "water") var pickup_kind := "supply"
@export var display_name := "Supply cache"
signal collected(pickup_id: String, kind: String)

var is_collected := false

func _ready() -> void:
    collision_layer = 2
    collision_mask = 0
    var shape := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 1.0
    shape.shape = sphere
    add_child(shape)
    var asset := "survival/box-large"
    var scale := Vector3(0.8,0.65,0.75)
    var tint := Color(1.0,0.91,0.67)
    match pickup_kind:
        "medical":
            tint = Color(0.58,1.0,0.81)
        "scrap":
            asset = "survival/resource-planks"
            scale = Vector3(0.8,0.22,0.75)
            tint = Color(0.84,0.89,0.94)
        "wood":
            asset = "survival/resource-wood"
            scale = Vector3(0.85,0.4,0.65)
        "food":
            asset = "food/ration"
            # Four real shelf-stable items, fitted at the source model scale.
            scale = Vector3(0.53,0.24,0.14)
            tint = Color(0.95,0.85,0.63)
        "water":
            asset = "survival/bottle-large"
            scale = Vector3(0.18,0.28,0.14)
            tint = Color(0.60,0.82,1.0)
    AfterfallArt.instance(self, asset, Vector3(0,-0.25,0),scale,0.2,tint)
    var marker := Label3D.new()
    marker.text = "◆"
    marker.font_size = 44
    marker.outline_size = 6
    marker.modulate = tint
    marker.position.y = 1.0
    marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    marker.pixel_size = 0.008
    marker.visibility_range_end = 15.0
    marker.visibility_range_end_margin = 4.0
    add_child(marker)

func interact(player: AfterfallPlayer) -> void:
    if is_collected:
        return
    is_collected = true
    player.collect_supply(pickup_kind)
    collected.emit(name, pickup_kind)
    queue_free()
