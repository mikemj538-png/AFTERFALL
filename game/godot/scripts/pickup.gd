extends Area3D
class_name AfterfallPickup

@export_enum("supply", "medical", "scrap") var pickup_kind := "supply"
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
    var visual := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(0.8, 0.65, 0.65)
    visual.mesh = mesh
    visual.position.y = 0.45
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.68, 0.48, 0.22) if pickup_kind == "supply" else (Color(0.2, 0.62, 0.45) if pickup_kind == "medical" else Color(0.55, 0.58, 0.6))
    mat.roughness = 0.9
    visual.material_override = mat
    add_child(visual)

func interact(player: AfterfallPlayer) -> void:
    if is_collected:
        return
    is_collected = true
    player.collect_supply(pickup_kind)
    collected.emit(name, pickup_kind)
    queue_free()
