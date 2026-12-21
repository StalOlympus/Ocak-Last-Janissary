class_name WeaponLoadoutComponent
extends Node

enum WeaponMode {
	SWORD_COMBAT,
	MUSKET_AIM,
	HOLSTERED,
}

@export var model_root: NodePath
@export var cel_applier_path: NodePath
@export var yatagan_scene: PackedScene
@export var musket_scene: PackedScene
@export var muzzle_local_offset: Vector3 = Vector3(0.86, 0.085, 0.0)

var current_mode: WeaponMode = WeaponMode.SWORD_COMBAT

var _yatagan: Node3D
var _musket: Node3D
var _muzzle_point: Marker3D
var _sockets: Dictionary = {}


func _ready() -> void:
	call_deferred("_setup_weapons")


func _setup_weapons() -> void:
	var root := get_node_or_null(model_root)
	if root == null:
		push_warning("WeaponLoadoutComponent: model_root not found")
		return

	var skeleton := _find_skeleton(root)
	_sockets["Socket_Yatagan_Hand"] = _resolve_or_create_socket(
		root, skeleton, "Socket_Yatagan_Hand", "mixamorig:RightHand",
		Vector3(0.03, 0.0226, -0.0181), Vector3(1.7485, -0.167, 0.3612)
	)
	_sockets["Socket_Yatagan_Hip"] = _resolve_or_create_socket(
		root, skeleton, "Socket_Yatagan_Hip", "mixamorig:Hips",
		Vector3(0.21, -0.1363, 0.04), Vector3(0.2393, 2.3005, 1.7506)
	)
	_sockets["Socket_Musket_Back"] = _resolve_or_create_socket(
		root, skeleton, "Socket_Musket_Back", "mixamorig:Spine2",
		Vector3(-0.1561, -0.2066, -0.1036), Vector3(-2.1857, 0.0, 2.3207)
	)
	_sockets["Socket_Musket_Hand"] = _resolve_or_create_socket(
		root, skeleton, "Socket_Musket_Hand", "mixamorig:RightHand",
		Vector3(0.0393, 0.083, 0.0135), Vector3(1.5066, -0.1471, 1.3493)
	)

	var cel_applier := get_node_or_null(cel_applier_path) as CelMaterialApplier

	if yatagan_scene:
		_yatagan = yatagan_scene.instantiate() as Node3D
		if _yatagan:
			_yatagan.name = "EquippedYatagan"
			if cel_applier:
				cel_applier.apply_to_node(_yatagan)

	if musket_scene:
		_musket = musket_scene.instantiate() as Node3D
		if _musket:
			_musket.name = "EquippedMusket"
			if cel_applier:
				cel_applier.apply_to_node(_musket)
			_muzzle_point = Marker3D.new()
			_muzzle_point.name = "MuzzlePoint"
			_muzzle_point.position = muzzle_local_offset
			_musket.add_child(_muzzle_point)

	set_mode(current_mode)


func set_mode(mode: WeaponMode) -> void:
	current_mode = mode
	if _musket:
		_musket.transform = Transform3D.IDENTITY
	match mode:
		WeaponMode.SWORD_COMBAT:
			_attach(_yatagan, _sockets.get("Socket_Yatagan_Hand"))
			_attach(_musket, _sockets.get("Socket_Musket_Back"))
		WeaponMode.MUSKET_AIM:
			_attach(_yatagan, _sockets.get("Socket_Yatagan_Hip"))
			_attach(_musket, _sockets.get("Socket_Musket_Hand"))
		WeaponMode.HOLSTERED:
			_attach(_yatagan, _sockets.get("Socket_Yatagan_Hip"))
			_attach(_musket, _sockets.get("Socket_Musket_Back"))


func set_musket_aim_up(aim_up: bool) -> void:
	if _musket and current_mode == WeaponMode.MUSKET_AIM:
		_musket.rotation = Vector3(0.0, 0.0, 0.58 if aim_up else 0.0)


func get_mode_name() -> String:
	match current_mode:
		WeaponMode.SWORD_COMBAT:
			return "SWORD_COMBAT"
		WeaponMode.MUSKET_AIM:
			return "MUSKET_AIM"
		_:
			return "HOLSTERED"


func get_muzzle_world_position() -> Vector3:
	if _muzzle_point and _muzzle_point.is_inside_tree():
		return _muzzle_point.global_position
	if _musket and _musket.is_inside_tree():
		return _musket.to_global(muzzle_local_offset)
	var actor_node := get_parent() as Node3D
	return (actor_node.global_position + Vector3(0.0, 1.25, 0.0)) if actor_node else Vector3.ZERO


func _attach(weapon: Node3D, socket: Node3D) -> void:
	if weapon == null or socket == null:
		return
	if weapon.get_parent() == socket:
		return
	if weapon.get_parent():
		weapon.get_parent().remove_child(weapon)
	socket.add_child(weapon)
	weapon.transform = Transform3D.IDENTITY


func _resolve_or_create_socket(
	root: Node,
	skeleton: Skeleton3D,
	socket_name: String,
	bone_name: String,
	blender_loc: Vector3,
	blender_euler: Vector3
) -> Node3D:
	var existing := root.find_child(socket_name, true, false) as Node3D
	if existing:
		print("[WeaponLoadout] Found glTF socket '%s' (parent=%s)" % [socket_name, String(existing.get_parent().name) if existing.get_parent() else "none"])
		return existing

	if skeleton == null:
		var fallback := Node3D.new()
		fallback.name = socket_name
		root.add_child(fallback)
		return fallback

	var attach := BoneAttachment3D.new()
	attach.name = "Attach_" + socket_name
	attach.bone_name = bone_name
	skeleton.add_child(attach)

	var mount := Node3D.new()
	mount.name = socket_name
	# Blender Z-up -> Godot Y-up coordinate mapping: (x, z, -y)
	mount.position = Vector3(blender_loc.x, blender_loc.z, -blender_loc.y)
	var b_basis := Basis.from_euler(blender_euler, EULER_ORDER_XYZ)
	var conv := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	mount.basis = conv * b_basis * conv.inverse()
	attach.add_child(mount)
	print("[WeaponLoadout] Created BoneAttachment3D fallback '%s' on '%s'" % [socket_name, bone_name])
	return mount


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found:
			return found
	return null
