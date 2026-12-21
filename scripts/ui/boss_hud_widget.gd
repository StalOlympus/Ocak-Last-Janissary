class_name BossHUDWidget
extends Control
## Bottom-center Neo-Ottoman boss HP, trailing ghost damage bar, posture gauge, and phase badge.

const PATH_BAR_FRAME := "res://assets/textures/ui/gothic/Loading_frame.png"
const PATH_POSTURE_FRAME := "res://assets/textures/ui/gothic/HPbar_hero_background_01_frame.png"
const PATH_LINE_DARK := "res://assets/textures/ui/gothic/G_Line_Dark.png"
const PATH_LINE_RED := "res://assets/textures/ui/gothic/G_Line_red.png"
const PATH_LINE_YELLOW := "res://assets/textures/ui/gothic/G_Line_yellow.png"

var _boss: BossController
var _name_label: Label
var _subtitle_label: Label
var _phase_pill: PanelContainer
var _ghost_fill: ColorRect
var _hp_bar: TextureProgressBar
var _exec_tick: ColorRect
var _posture_bar: TextureProgressBar
var _broken_label: Label
var _ghost_hp_ratio: float = 1.0
var _pulse_time: float = 0.0
var _was_dead: bool = false
var _was_phase2: bool = false
var _phase2_whisper_shown: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -245.0
	offset_right = 245.0
	offset_top = -76.0
	offset_bottom = -8.0
	_build_ui()
	_find_boss()


func _process(delta: float) -> void:
	_pulse_time += delta
	if _boss == null or not is_instance_valid(_boss):
		_find_boss()
	if _boss == null:
		visible = false
		return

	if not _boss.combat_active and not _boss.is_dead():
		visible = false
		return
	var dead := _boss.is_dead()
	if dead:
		if not _was_dead:
			_was_dead = true
			create_tween().tween_property(self, "modulate:a", 0.0, 0.45)
		return
	if _was_dead:
		_was_dead = false
		_was_phase2 = false
		modulate.a = 1.0
		_ghost_hp_ratio = 1.0
	visible = true

	var hp_ratio := _boss.get_hp_ratio()
	_hp_bar.value = hp_ratio * 100.0
	if hp_ratio > _ghost_hp_ratio:
		_ghost_hp_ratio = hp_ratio
	else:
		_ghost_hp_ratio = lerpf(_ghost_hp_ratio, hp_ratio, clampf(delta * 4.2, 0.0, 1.0))
	_ghost_fill.size.x = 454.0 * _ghost_hp_ratio

	var broken := _boss.is_posture_broken()
	if _boss.health and _boss.health.max_posture > 0:
		var pos_ratio := 1.0 if broken else clampf(float(_boss.health.current_posture) / float(_boss.health.max_posture), 0.0, 1.0)
		_posture_bar.value = pos_ratio * 100.0
	_posture_bar.tint_progress = OttomanUIStyle.CRIMSON.lerp(OttomanUIStyle.AMBER, 0.5 + 0.5 * sin(_pulse_time * 9.0)) if broken else OttomanUIStyle.AMBER

	var p2 := _boss.is_phase2()
	_phase_pill.visible = p2
	if p2 and not _was_phase2 and visible and _boss.combat_active:
		_was_phase2 = true
		var hud := get_parent().get_parent() as CombatHUD
		if hud:
			hud.show_banner("PHASE II  ◆  OCAK FURY", _boss.boss_display_name + " UNLEASHES FULL STANCE", OttomanUIStyle.CRIMSON, 2.2)
			var w := Chapter01Story.get_whisper(&"phase2")
			if not w.is_empty() and not _phase2_whisper_shown:
				_phase2_whisper_shown = true
				hud.show_whisper(String(w["speaker"]), String(w["text"]), w["accent"] as Color, 3.8)
	elif not p2:
		_was_phase2 = false
	_broken_label.visible = broken
	if broken:
		_broken_label.modulate.a = 0.65 + 0.35 * sin(_pulse_time * 9.0)


func _find_boss() -> void:
	for n in get_tree().get_nodes_in_group(CombatQuery.ENEMY_GROUP):
		if n is BossController and (n as BossController).is_boss_encounter:
			_boss = n as BossController
			_name_label.text = _boss.boss_display_name
			_subtitle_label.text = "  —  " + _boss.boss_subtitle
			_exec_tick.position.x = 18.0 + 454.0 * clampf(_boss.execute_hp_threshold_ratio, 0.05, 0.95)
			_ghost_hp_ratio = _boss.get_hp_ratio()
			_was_phase2 = _boss.is_phase2()
			return


func _build_ui() -> void:
	var header := HBoxContainer.new()
	header.position = Vector2(18.0, 0.0)
	header.size = Vector2(454.0, 20.0)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(header)

	_name_label = Label.new()
	OttomanUIStyle.style_label(_name_label, 13, OttomanUIStyle.IVORY, &"bold", 2)
	_name_label.text = "TURNCOAT JANISSARY"
	header.add_child(_name_label)

	_subtitle_label = Label.new()
	OttomanUIStyle.style_label(_subtitle_label, 11, OttomanUIStyle.BRASS, &"semibold", 2)
	_subtitle_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_subtitle_label.text = "  —  HAİN BÖLÜKBAŞI"
	header.add_child(_subtitle_label)

	_phase_pill = PanelContainer.new()
	_phase_pill.add_theme_stylebox_override(&"panel", OttomanUIStyle.make_flat_box(Color(0.45, 0.06, 0.12, 0.92), OttomanUIStyle.BRASS_BRIGHT, 1, 6.0, 1.0))
	_phase_pill.visible = false
	var phase_lbl := Label.new()
	OttomanUIStyle.style_label(phase_lbl, 9, OttomanUIStyle.BRASS_BRIGHT, &"black", 1)
	phase_lbl.text = "PHASE II"
	_phase_pill.add_child(phase_lbl)
	header.add_child(_phase_pill)

	add_child(_make_tex(PATH_LINE_DARK, Vector2(18.0, 24.0), Vector2(454.0, 14.0), Color(0.75, 0.78, 0.85, 0.95)))
	_ghost_fill = ColorRect.new()
	_ghost_fill.position = Vector2(18.0, 24.0)
	_ghost_fill.size = Vector2(454.0, 14.0)
	_ghost_fill.color = Color("F5D99B")
	_ghost_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ghost_fill)

	_hp_bar = TextureProgressBar.new()
	_hp_bar.nine_patch_stretch = true
	_hp_bar.max_value = 100.0
	_hp_bar.value = 100.0
	_hp_bar.texture_progress = load(PATH_LINE_RED) as Texture2D
	_hp_bar.position = Vector2(18.0, 24.0)
	_hp_bar.custom_minimum_size = Vector2(454.0, 14.0)
	_hp_bar.size = Vector2(454.0, 14.0)
	_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hp_bar)

	_exec_tick = ColorRect.new()
	_exec_tick.position = Vector2(18.0 + 454.0 * 0.34, 22.0)
	_exec_tick.size = Vector2(2.0, 18.0)
	_exec_tick.color = OttomanUIStyle.BRASS_BRIGHT
	_exec_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_exec_tick)
	add_child(_make_tex(PATH_BAR_FRAME, Vector2(0.0, 20.0), Vector2(490.0, 22.0), OttomanUIStyle.BRASS))

	add_child(_make_tex(PATH_LINE_DARK, Vector2(78.0, 46.0), Vector2(334.0, 9.0), Color(0.70, 0.72, 0.80, 0.92)))
	_posture_bar = TextureProgressBar.new()
	_posture_bar.nine_patch_stretch = true
	_posture_bar.max_value = 100.0
	_posture_bar.value = 0.0
	_posture_bar.texture_progress = load(PATH_LINE_YELLOW) as Texture2D
	_posture_bar.position = Vector2(78.0, 46.0)
	_posture_bar.custom_minimum_size = Vector2(334.0, 9.0)
	_posture_bar.size = Vector2(334.0, 9.0)
	_posture_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_posture_bar)
	add_child(_make_tex(PATH_POSTURE_FRAME, Vector2(75.0, 45.0), Vector2(340.0, 11.0), OttomanUIStyle.BRASS_DIM))

	_broken_label = Label.new()
	_broken_label.position = Vector2(75.0, 56.0)
	_broken_label.size = Vector2(340.0, 14.0)
	_broken_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	OttomanUIStyle.style_label(_broken_label, 10, OttomanUIStyle.AMBER, &"black", 2)
	_broken_label.text = "POSTURE BROKEN  ◆  EXECUTE [LMB / E]"
	_broken_label.visible = false
	add_child(_broken_label)


func _make_tex(path: String, pos: Vector2, sz: Vector2, tint: Color) -> TextureRect:
	var tex_rect := TextureRect.new()
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
	tex_rect.texture = load(path) as Texture2D
	tex_rect.custom_minimum_size = sz
	tex_rect.position = pos
	tex_rect.size = sz
	tex_rect.modulate = tint
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tex_rect
