@tool
extends EditorScript
## Bakes a retargeted AnimationLibrary onto a normalized character scene and exports a self-contained .glb for external editing (Blender / Cascadeur).

const DEFAULT_CHARACTER_SCENE := "res://assets/models/bosses/turncoat_janissary/turncoat_janissary.fbx"
const DEFAULT_ANIM_LIBRARY := "res://assets/animations/bosses/turncoat_janissary/turncoat_janissary_anim_lib.tres"
const DEFAULT_OUTPUT_GLB := "C:/Users/furka/Desktop/turncoat janissary/turncoat_janissary_retargeted_for_edit.glb"


func _run() -> void:
	var err := export_character_with_library(
		DEFAULT_CHARACTER_SCENE,
		DEFAULT_ANIM_LIBRARY,
		DEFAULT_OUTPUT_GLB
	)
	if err == OK:
		print("[ExportRetargetedGLB] Exported baked GLB to: ", DEFAULT_OUTPUT_GLB)
	else:
		push_error("[ExportRetargetedGLB] Failed with error code: %d" % err)


static func export_character_with_library(
	character_scene_path: String,
	anim_library_path: String,
	output_glb_path: String
) -> Error:
	var char_scene: PackedScene = load(character_scene_path)
	if char_scene == null:
		push_error("Failed to load character scene: " + character_scene_path)
		return ERR_CANT_OPEN

	var anim_lib: AnimationLibrary = load(anim_library_path)
	if anim_lib == null:
		push_error("Failed to load AnimationLibrary: " + anim_library_path)
		return ERR_CANT_OPEN

	var export_root := char_scene.instantiate()
	var skel := _find_skeleton(export_root)
	var baked_lib := _bake_motion_scale(anim_lib, skel)

	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	export_root.add_child(ap)
	ap.root_node = NodePath("..")
	var err := ap.add_animation_library("", baked_lib)
	if err != OK:
		export_root.free()
		push_error("Failed to attach AnimationLibrary: " + str(err))
		return err

	var gltf := GLTFDocument.new()
	var state := GLTFState.new()
	err = gltf.append_from_scene(export_root, state)
	if err != OK:
		export_root.free()
		push_error("GLTFDocument.append_from_scene failed: " + str(err))
		return err

	err = gltf.write_to_filesystem(state, output_glb_path)
	export_root.free()
	return err


static func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var found := _find_skeleton(c)
		if found != null:
			return found
	return null


static func _bake_motion_scale(src_lib: AnimationLibrary, skel: Skeleton3D) -> AnimationLibrary:
	var m_scale := skel.motion_scale if skel != null else 1.0
	if skel != null:
		skel.motion_scale = 1.0
	if is_equal_approx(m_scale, 1.0):
		return src_lib

	var baked := AnimationLibrary.new()
	for anim_name in src_lib.get_animation_list():
		var anim_copy: Animation = src_lib.get_animation(anim_name).duplicate(true)
		for t in anim_copy.get_track_count():
			if anim_copy.track_get_type(t) == Animation.TYPE_POSITION_3D:
				for k in anim_copy.track_get_key_count(t):
					var v: Vector3 = anim_copy.track_get_key_value(t, k)
					anim_copy.track_set_key_value(t, k, v * m_scale)
		baked.add_animation(anim_name, anim_copy)
	return baked
