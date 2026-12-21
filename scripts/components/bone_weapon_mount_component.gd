class_name BoneWeaponMountComponent
extends Node
## Instantiates a weapon scene onto a skeleton BoneAttachment3D and applies cel materials.

signal weapon_equipped(weapon: Node3D)

@export var weapon_scene: PackedScene
@export var bone_name: StringName = &"RightHand"
@export var attachment_name: StringName = &"Attach_TurncoatKilic"
@export var weapon_node_name: StringName = &"EquippedTurncoatKilic"
@export var mount_position: Vector3 = Vector3(0.004, 0.055, 0.024)
@export var mount_rotation_deg: Vector3 = Vector3(180.0, 0.0, 12.0)
@export var mount_scale: Vector3 = Vector3(0.54, 0.54, 0.54)
@export var model_root_path: NodePath = ^"../ModelPivot"
@export var cel_applier_path: NodePath = ^"../CelMaterialApplier"

var weapon_instance: Node3D
var _attachment: BoneAttachment3D


func _ready() -> void:
	call_deferred("equip")


func equip() -> Node3D:
	if weapon_scene == null:
		return null
	var model_root := get_node_or_null(model_root_path) as Node3D
	if model_root == null:
		return null
	var skel := _find_skeleton(model_root)
	if skel == null:
		push_warning("%s: Skeleton3D not found under %s" % [get_parent().name if get_parent() else name, model_root_path])
		return null

	if _attachment and is_instance_valid(_attachment):
		_attachment.queue_free()
		_attachment = null
		weapon_instance = null

	_attachment = BoneAttachment3D.new()
	_attachment.name = attachment_name
	_attachment.bone_name = bone_name
	skel.add_child(_attachment)

	var mount := Node3D.new()
	mount.name = "WeaponMount"
	mount.position = mount_position
	mount.rotation_degrees = mount_rotation_deg
	mount.scale = mount_scale
	_attachment.add_child(mount)

	weapon_instance = weapon_scene.instantiate() as Node3D
	if weapon_instance:
		weapon_instance.name = weapon_node_name
		mount.add_child(weapon_instance)
		var cel_applier := get_node_or_null(cel_applier_path) as CelMaterialApplier
		if cel_applier:
			cel_applier.apply_to_node(weapon_instance)
		weapon_equipped.emit(weapon_instance)
	return weapon_instance


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found:
			return found
	return null
