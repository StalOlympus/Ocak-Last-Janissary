class_name OcakShrineCheckpoint
extends Node3D
## Pre-boss Ocak brazier checkpoint restoring HP, flasks, and saving respawn position.

signal checkpoint_activated(shrine: OcakShrineCheckpoint)

@export var trigger_radius: float = 1.65
@export var shrine_title: String = "OCAK SHRINE KINDLED"
@export var shrine_subtitle: String = "HP & FLASKS RESTORED  ◆  CHECKPOINT SAVED"

var kindled: bool = false
var enabled: bool = true

var _fire: StylizedFireEmitter
var _rim_mat: StandardMaterial3D


func _ready() -> void:
	_build_visuals()
	_apply_visual_state(false)


func _physics_process(_delta: float) -> void:
	if not enabled or kindled:
		return
	var player := CombatQuery.get_player(self) as PlayerController
	if player == null or (player.health and player.health.is_dead):
		return
	if absf(player.global_position.x - global_position.x) <= trigger_radius and absf(player.global_position.y - global_position.y) <= 2.2:
		activate(player)


func activate(player: PlayerController) -> void:
	kindled = true
	_apply_visual_state(true)
	player.heal_hit_pip(99)
	player.refill_flasks()
	player.set_checkpoint(Vector3(global_position.x, 0.02, 0.0))
	if player.vfx:
		player.vfx.spawn_flask_pulse()
	CombatQuery.play_sfx(self, &"scifi_overdrive_burst", -6.0, 0.03, 1.05)
	checkpoint_activated.emit(self)


func reset_shrine() -> void:
	kindled = false
	enabled = true
	_apply_visual_state(false)


func _apply_visual_state(lit: bool) -> void:
	if _fire:
		var s := 1.15 if lit else 0.55
		_fire.scale = Vector3(s, s, s)
	if _rim_mat:
		_rim_mat.albedo_color = Color("18D6D0") if lit else Color("8C662C")


func _build_visuals() -> void:
	var bronze_mat := StandardMaterial3D.new()
	bronze_mat.albedo_color = Color(0.42, 0.30, 0.14, 1.0)
	bronze_mat.metallic = 0.72
	bronze_mat.roughness = 0.45

	var base := MeshInstance3D.new()
	var base_cyl := CylinderMesh.new()
	base_cyl.top_radius = 0.32
	base_cyl.bottom_radius = 0.44
	base_cyl.height = 0.62
	base_cyl.radial_segments = 10
	base.mesh = base_cyl
	base.position = Vector3(0.0, 0.31, 0.0)
	base.material_override = bronze_mat
	add_child(base)

	var bowl := MeshInstance3D.new()
	var bowl_cyl := CylinderMesh.new()
	bowl_cyl.top_radius = 0.46
	bowl_cyl.bottom_radius = 0.28
	bowl_cyl.height = 0.24
	bowl_cyl.radial_segments = 10
	bowl.mesh = bowl_cyl
	bowl.position = Vector3(0.0, 0.72, 0.0)
	bowl.material_override = bronze_mat
	add_child(bowl)

	_rim_mat = VFXFactory.make_unshaded_material(Color("8C662C"), 2)
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.41
	torus.outer_radius = 0.47
	torus.rings = 14
	torus.ring_segments = 6
	rim.mesh = torus
	rim.position = Vector3(0.0, 0.84, 0.0)
	rim.material_override = _rim_mat
	add_child(rim)

	_fire = StylizedFireEmitter.new()
	_fire.name = "ShrineFlame"
	_fire.position = Vector3(0.0, 0.84, 0.0)
	add_child(_fire)
