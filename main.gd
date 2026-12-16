extends Node3D

const PlayerScript = preload("res://player.gd")
const ROOM_SIZE := Vector2(14.0, 10.0)
const SAVE_PATH := "user://paper_door_save.cfg"
const ITEM_DATA := {
	"brass_key": {"name": "铜钥匙", "icon": "钥", "description": "钥匙柄刻着一个“厢”字。铜面上有被反复摩挲的痕迹。"},
	"red_thread": {"name": "母亲的红线", "icon": "线", "description": "红线系着一枚褪色铜钱。线头还留着体温似的柔软。"},
	"family_letter": {"name": "泛黄家书", "icon": "信", "description": "信上只留下半句：阿娘生于……冬月初三。墨迹被雨水晕开。"}
}

var playing := false
var modal_open := false
var current_room := "前厅"
var room_root: Node3D
var player: CharacterBody3D
var player_ray: RayCast3D
var ui: CanvasLayer
var preview_camera: Camera3D
var menu_layer: Control
var hud_layer: Control
var task_label: Label
var prompt_label: Label
var message_label: Label
var inventory_label: Label
var note_panel: PanelContainer
var inventory_panel: PanelContainer
var inventory_detail: Label
var inventory_action_button: Button
var inventory_slots: Array[Button] = []
var continue_button: Button
var save_exit_button: Button
var sound_button: Button
var about_dialog: AcceptDialog
var ending_layer: Control
var pickup_visuals: Dictionary = {}
var audio_player: AudioStreamPlayer
var audio_playback: AudioStreamGeneratorPlayback
var effect_player: AudioStreamPlayer
var effect_playback: AudioStreamGeneratorPlayback
var effect_kind := ""
var effect_clock := 0.0
var effect_duration := 0.0
var effect_phase := 0.0
var flicker_lights: Array[OmniLight3D] = []
var noise_state := 0.0
var sound_on := true
var key_found := false
var letter_found := false
var thread_found := false
var mirror_read := false
var statue_read := false
var guardian_called := false
var guardian_knocks := 0
var guardian_awake := false
var ritual_tied := false
var ritual_step := 0
var ending := false
var message_timer := 0.0
var objective := "调查供桌，找一把能打开厢房的钥匙。"
var notes: Array[String] = []
var inventory_ids: Array[String] = []
var selected_item_id := ""
var armed_item_id := ""

func _ready() -> void:
	_build_environment()
	_build_ui()
	_build_audio()
	_build_room("前厅")
	show_title()

func _process(delta: float) -> void:
	if message_timer > 0.0:
		message_timer -= delta
		if message_timer <= 0.0 and is_instance_valid(message_label):
			message_label.text = ""
	_fill_ambient()
	_fill_effect()
	_update_lanterns()

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("100e0d")
	sky_mat.sky_horizon_color = Color("30251c")
	sky_mat.ground_bottom_color = Color("080706")
	sky_mat.ground_horizon_color = Color("211a15")
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("78614b")
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color("211914")
	env.fog_density = 0.035
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-28, -25, 0)
	moon.light_color = Color("9a9385")
	moon.light_energy = 0.24
	moon.shadow_enabled = true
	add_child(moon)
	preview_camera = Camera3D.new()
	preview_camera.position = Vector3(0.0, 2.3, 10.8)
	preview_camera.fov = 63.0
	add_child(preview_camera)
	preview_camera.look_at(Vector3(0.0, 1.0, -1.1), Vector3.UP)
	preview_camera.current = true

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	hud_layer = Control.new()
	hud_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud_layer)
	var task_bg := ColorRect.new()
	task_bg.position = Vector2(24, 24)
	task_bg.size = Vector2(365, 111)
	task_bg.color = Color(0.035, 0.03, 0.027, 0.82)
	hud_layer.add_child(task_bg)
	var edge := ColorRect.new()
	edge.position = Vector2(24, 24)
	edge.size = Vector2(3, 111)
	edge.color = Color("91352e")
	hud_layer.add_child(edge)
	var task_head := _label("眼下要做", Vector2(44, 35), 13, Color("c0a981"))
	hud_layer.add_child(task_head)
	task_label = _label(objective, Vector2(44, 61), 16, Color("eadbc1"))
	task_label.size = Vector2(322, 58)
	task_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_layer.add_child(task_label)
	var cross := _label("·", Vector2(0, 0), 24, Color(0.91, 0.85, 0.72, 0.8))
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross.position = Vector2(-5, -17)
	hud_layer.add_child(cross)
	prompt_label = _label("", Vector2(0, 0), 16, Color("ead9b7"))
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.position = Vector2(-190, -92)
	prompt_label.size = Vector2(380, 36)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_layer.add_child(prompt_label)
	message_label = _label("", Vector2(0, 0), 17, Color("e7d7b9"))
	message_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	message_label.position = Vector2(-460, -54)
	message_label.size = Vector2(920, 38)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_layer.add_child(message_label)
	inventory_label = _label("", Vector2(26, 660), 14, Color("c8b28d"))
	inventory_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	inventory_label.position = Vector2(26, -42)
	inventory_label.size = Vector2(560, 24)
	hud_layer.add_child(inventory_label)
	var controls := _label("WASD 移动  ·  Shift 慢行  ·  F 调查  ·  Tab 物品栏  ·  N 手记  ·  Esc 暂停", Vector2(0, 0), 13, Color("a99a82"))
	controls.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	controls.position = Vector2(-490, -39)
	controls.size = Vector2(465, 22)
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud_layer.add_child(controls)
	var room_label := _label("", Vector2(0, 0), 14, Color("c0a981"))
	room_label.name = "RoomLabel"
	room_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	room_label.position = Vector2(-220, 27)
	room_label.size = Vector2(190, 24)
	room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud_layer.add_child(room_label)
	_build_notes_panel()
	_build_inventory_panel()
	_build_menu_layer()

func _build_menu_layer() -> void:
	menu_layer = Control.new()
	menu_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(menu_layer)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.025, 0.02, 0.019, 0.64)
	menu_layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(center)
	var stack := VBoxContainer.new()
	stack.custom_minimum_size = Vector2(390, 0)
	stack.add_theme_constant_override("separation", 13)
	center.add_child(stack)
	var title := _label("纸　门", Vector2.ZERO, 48, Color("e0cba4"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(title)
	var subtitle := _label("青溪村祠堂　·　第一夜", Vector2.ZERO, 15, Color("a59579"))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(subtitle)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 18
	stack.add_child(spacer)
	continue_button = _menu_button("继续游戏")
	continue_button.pressed.connect(_continue_game)
	stack.add_child(continue_button)
	var start := _menu_button("开始新游戏")
	start.pressed.connect(_start_game)
	stack.add_child(start)
	sound_button = _menu_button("音效：开")
	sound_button.pressed.connect(_toggle_sound)
	stack.add_child(sound_button)
	save_exit_button = _menu_button("保存并返回标题")
	save_exit_button.pressed.connect(_save_and_title)
	stack.add_child(save_exit_button)
	var quit := _menu_button("退出游戏")
	quit.pressed.connect(func(): get_tree().quit())
	stack.add_child(quit)
	var about := _menu_button("关于与开源信息")
	about.pressed.connect(func(): about_dialog.popup_centered())
	stack.add_child(about)
	var hint := _label("鼠标转动视角　·　WASD 移动　·　F 调查　·　Tab 物品栏", Vector2.ZERO, 13, Color("817763"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(hint)
	about_dialog = AcceptDialog.new()
	about_dialog.title = "关于《纸门》"
	about_dialog.dialog_text = "《纸门：青溪祠堂》\nGodot 4.8 · GDScript\n源代码采用 MIT 许可证；原创角色与场景素材将在素材说明中单独标注。"
	ui.add_child(about_dialog)

func _build_notes_panel() -> void:
	note_panel = PanelContainer.new()
	note_panel.position = Vector2(0, 0)
	note_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	note_panel.position = Vector2(-230, -180)
	note_panel.size = Vector2(460, 360)
	note_panel.visible = false
	hud_layer.add_child(note_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	note_panel.add_child(box)
	var title := _label("手　记", Vector2.ZERO, 22, Color("e0cba4"))
	box.add_child(title)
	var body := _label("尚未发现线索。", Vector2.ZERO, 15, Color("c7b99e"))
	body.name = "NotesBody"
	body.custom_minimum_size = Vector2(410, 230)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body)
	var close := _menu_button("合上手记  [N]")
	close.pressed.connect(func(): _close_modals())
	box.add_child(close)

func _build_inventory_panel() -> void:
	inventory_panel = PanelContainer.new()
	inventory_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	inventory_panel.position = Vector2(-360, -230)
	inventory_panel.size = Vector2(720, 460)
	inventory_panel.visible = false
	hud_layer.add_child(inventory_panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 16)
	inventory_panel.add_child(outer)
	var heading := _label("随身物件", Vector2.ZERO, 25, Color("e0cba4"))
	outer.add_child(heading)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	outer.add_child(row)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.custom_minimum_size = Vector2(365, 270)
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	row.add_child(grid)
	for i in range(6):
		var slot := _menu_button("空槽")
		slot.custom_minimum_size = Vector2(112, 78)
		slot.pressed.connect(_select_inventory_slot.bind(i))
		inventory_slots.append(slot)
		grid.add_child(slot)
	var detail_box := VBoxContainer.new()
	detail_box.custom_minimum_size = Vector2(285, 270)
	detail_box.add_theme_constant_override("separation", 12)
	row.add_child(detail_box)
	inventory_detail = _label("选择一个物件查看细节。", Vector2.ZERO, 16, Color("c7b99e"))
	inventory_detail.custom_minimum_size = Vector2(270, 150)
	inventory_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_box.add_child(inventory_detail)
	inventory_action_button = _menu_button("拿在手上")
	inventory_action_button.pressed.connect(_arm_selected_item)
	detail_box.add_child(inventory_action_button)
	var close := _menu_button("收起物品栏  [Tab]")
	close.pressed.connect(_close_modals)
	outer.add_child(close)
	_refresh_inventory_ui()

func _label(text: String, pos: Vector2, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

func _menu_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(360, 44)
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_color", Color("dfcfb0"))
	b.add_theme_color_override("font_hover_color", Color("fff0d0"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.12, 0.095, 0.075, 0.74)
	normal.border_color = Color("574636")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(3)
	b.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.21, 0.15, 0.1, 0.95)
	hover.border_color = Color("a27a49")
	b.add_theme_stylebox_override("hover", hover)
	return b

func show_title() -> void:
	playing = false
	modal_open = false
	if is_instance_valid(ending_layer):
		ending_layer.queue_free()
		ending_layer = null
	note_panel.visible = false
	inventory_panel.visible = false
	menu_layer.visible = true
	hud_layer.visible = false
	continue_button.visible = FileAccess.file_exists(SAVE_PATH)
	save_exit_button.visible = is_instance_valid(player)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(preview_camera): preview_camera.current = true

func _start_game() -> void:
	key_found = false
	letter_found = false
	thread_found = false
	mirror_read = false
	statue_read = false
	guardian_called = false
	guardian_knocks = 0
	guardian_awake = false
	ritual_tied = false
	ritual_step = 0
	ending = false
	if is_instance_valid(ending_layer):
		ending_layer.queue_free()
		ending_layer = null
	objective = "调查供桌，找一把能打开厢房的钥匙。"
	task_label.text = objective
	notes.clear()
	inventory_ids.clear()
	selected_item_id = ""
	armed_item_id = ""
	_refresh_inventory_ui()
	menu_layer.visible = false
	hud_layer.visible = true
	playing = true
	modal_open = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not is_instance_valid(player):
		_create_player()
	player.camera.current = true
	player.position = Vector3(0, 0.1, 3.15)
	player.rotation.y = 0.0
	player.camera.rotation.x = 0.0
	_build_room("前厅")
	_show_message("祠堂的门在身后合上。雨声里，像有人喊了你的乳名。")
	_save_game()

func _continue_game() -> void:
	var save := ConfigFile.new()
	if save.load(SAVE_PATH) != OK:
		_show_message("存档无法读取，将开始新游戏。")
		_start_game()
		return
	key_found = save.get_value("story", "key_found", false)
	letter_found = save.get_value("story", "letter_found", false)
	thread_found = save.get_value("story", "thread_found", false)
	mirror_read = save.get_value("story", "mirror_read", false)
	statue_read = save.get_value("story", "statue_read", false)
	ending = save.get_value("story", "ending", false)
	current_room = save.get_value("story", "room", "前厅")
	objective = save.get_value("story", "objective", "调查供桌，找一把能打开厢房的钥匙。")
	var saved_notes: PackedStringArray = save.get_value("story", "notes", PackedStringArray())
	var saved_items: PackedStringArray = save.get_value("story", "items", PackedStringArray())
	notes.clear()
	inventory_ids.clear()
	for note in saved_notes: notes.append(note)
	for item_id in saved_items:
		if ITEM_DATA.has(item_id): inventory_ids.append(item_id)
	armed_item_id = save.get_value("story", "armed_item", "")
	sound_on = save.get_value("settings", "sound_on", true)
	if is_instance_valid(audio_player): audio_player.volume_db = -19.0 if sound_on else -80.0
	if is_instance_valid(effect_player): effect_player.volume_db = -7.0 if sound_on else -80.0
	if is_instance_valid(sound_button): sound_button.text = "音效：开" if sound_on else "音效：关"
	guardian_called = save.get_value("story", "guardian_called", false)
	guardian_knocks = save.get_value("story", "guardian_knocks", 0)
	guardian_awake = save.get_value("story", "guardian_awake", false)
	ritual_tied = save.get_value("story", "ritual_tied", false)
	ritual_step = save.get_value("story", "ritual_step", 0)
	if not is_instance_valid(player):
		_create_player()
	player.camera.current = true
	_build_room(current_room)
	player.position = save.get_value("player", "position", Vector3(0, 0.1, 3.15))
	player.rotation.y = save.get_value("player", "yaw", 0.0)
	player.camera.rotation.x = save.get_value("player", "pitch", 0.0)
	task_label.text = objective
	_refresh_inventory_ui()
	playing = true
	modal_open = false
	menu_layer.visible = false
	hud_layer.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_show_message("你从记忆断开的地方醒来。")
	if ending:
		_show_ending()

func _save_game() -> void:
	if not is_instance_valid(player):
		return
	var save := ConfigFile.new()
	save.set_value("story", "key_found", key_found)
	save.set_value("story", "letter_found", letter_found)
	save.set_value("story", "thread_found", thread_found)
	save.set_value("story", "mirror_read", mirror_read)
	save.set_value("story", "statue_read", statue_read)
	save.set_value("story", "guardian_called", guardian_called)
	save.set_value("story", "guardian_knocks", guardian_knocks)
	save.set_value("story", "guardian_awake", guardian_awake)
	save.set_value("story", "ritual_tied", ritual_tied)
	save.set_value("story", "ritual_step", ritual_step)
	save.set_value("story", "ending", ending)
	save.set_value("story", "room", current_room)
	save.set_value("story", "objective", objective)
	save.set_value("story", "notes", PackedStringArray(notes))
	save.set_value("story", "items", PackedStringArray(inventory_ids))
	save.set_value("story", "armed_item", armed_item_id)
	save.set_value("player", "position", player.position)
	save.set_value("player", "yaw", player.rotation.y)
	save.set_value("player", "pitch", player.camera.rotation.x)
	save.set_value("settings", "sound_on", sound_on)
	save.save(SAVE_PATH)
	if is_instance_valid(continue_button):
		continue_button.visible = true

func toggle_pause() -> void:
	if not playing:
		return
	playing = false
	modal_open = false
	note_panel.visible = false
	inventory_panel.visible = false
	_save_game()
	menu_layer.visible = true
	hud_layer.visible = false
	continue_button.visible = FileAccess.file_exists(SAVE_PATH)
	save_exit_button.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func toggle_notes() -> void:
	if not playing:
		return
	if inventory_panel.visible:
		inventory_panel.visible = false
		note_panel.visible = true
	else:
		note_panel.visible = not note_panel.visible
	var body: Label = note_panel.find_child("NotesBody", true, false)
	body.text = "\n".join(notes) if not notes.is_empty() else "尚未发现线索。"
	modal_open = note_panel.visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if modal_open else Input.MOUSE_MODE_CAPTURED

func toggle_inventory() -> void:
	if not playing:
		return
	if note_panel.visible:
		note_panel.visible = false
		inventory_panel.visible = true
	else:
		inventory_panel.visible = not inventory_panel.visible
	modal_open = inventory_panel.visible
	_refresh_inventory_ui()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if modal_open else Input.MOUSE_MODE_CAPTURED

func _close_modals() -> void:
	note_panel.visible = false
	inventory_panel.visible = false
	modal_open = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if playing else Input.MOUSE_MODE_VISIBLE

func _select_inventory_slot(index: int) -> void:
	if index < 0 or index >= inventory_ids.size():
		selected_item_id = ""
	else:
		selected_item_id = inventory_ids[index]
	_refresh_inventory_ui()

func _arm_selected_item() -> void:
	if selected_item_id.is_empty():
		return
	armed_item_id = selected_item_id
	var item: Dictionary = ITEM_DATA[selected_item_id]
	_close_modals()
	_save_game()
	_show_message("你拿出了" + item.name + "。看向合适的物件，按 F 使用。")

func _refresh_inventory_ui() -> void:
	if not is_instance_valid(inventory_label):
		return
	var names: Array[String] = []
	for item_id in inventory_ids:
		if ITEM_DATA.has(item_id): names.append(ITEM_DATA[item_id].name)
	inventory_label.text = "随身：" + ("　".join(names) if not names.is_empty() else "空")
	if not armed_item_id.is_empty() and ITEM_DATA.has(armed_item_id):
		inventory_label.text += "　·　手持：" + ITEM_DATA[armed_item_id].name
	if not is_instance_valid(inventory_panel):
		return
	for i in range(inventory_slots.size()):
		var slot: Button = inventory_slots[i]
		if i < inventory_ids.size():
			var data: Dictionary = ITEM_DATA[inventory_ids[i]]
			slot.text = "［" + data.icon + "］\n" + data.name
			slot.disabled = false
			slot.modulate = Color("e4cfa8") if selected_item_id == inventory_ids[i] else Color.WHITE
		else:
			slot.text = "—\n空槽"
			slot.disabled = true
			slot.modulate = Color("938878")
	if selected_item_id.is_empty() or not ITEM_DATA.has(selected_item_id):
		inventory_detail.text = "选择一个物件查看细节。"
		inventory_action_button.disabled = true
	else:
		var selected: Dictionary = ITEM_DATA[selected_item_id]
		inventory_detail.text = selected.name + "\n\n" + selected.description
		inventory_action_button.disabled = false
		inventory_action_button.text = "拿在手上"

func _add_item(item_id: String) -> void:
	if ITEM_DATA.has(item_id) and not inventory_ids.has(item_id):
		inventory_ids.append(item_id)
		selected_item_id = item_id
		_refresh_inventory_ui()
		_save_game()

func _save_and_title() -> void:
	_save_game()
	show_title()

func _toggle_sound() -> void:
	sound_on = not sound_on
	if is_instance_valid(audio_player): audio_player.volume_db = -80.0 if not sound_on else -19.0
	if is_instance_valid(effect_player): effect_player.volume_db = -80.0 if not sound_on else -7.0
	if is_instance_valid(sound_button): sound_button.text = "音效：开" if sound_on else "音效：关"
	_save_game()

func _build_audio() -> void:
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = 22050
	stream.buffer_length = 0.5
	audio_player = AudioStreamPlayer.new()
	audio_player.stream = stream
	audio_player.volume_db = -19.0
	add_child(audio_player)
	audio_player.play()
	audio_playback = audio_player.get_stream_playback() as AudioStreamGeneratorPlayback
	var fx_stream := AudioStreamGenerator.new()
	fx_stream.mix_rate = 22050
	fx_stream.buffer_length = 0.25
	effect_player = AudioStreamPlayer.new()
	effect_player.stream = fx_stream
	effect_player.volume_db = -7.0
	add_child(effect_player)
	effect_player.play()
	effect_playback = effect_player.get_stream_playback() as AudioStreamGeneratorPlayback

func play_sfx(kind: String) -> void:
	if not sound_on: return
	effect_kind = kind
	effect_clock = 0.0
	effect_duration = 0.32 if kind in ["door", "ritual"] else (0.09 if kind == "step" else 0.18)
	effect_phase = 0.0

func _fill_effect() -> void:
	if not is_instance_valid(effect_playback) or not sound_on or effect_kind.is_empty(): return
	var count := mini(effect_playback.get_frames_available(), 512)
	for i in range(count):
		var t := effect_clock
		if t >= effect_duration:
			effect_kind = ""
			break
		var freq := 520.0
		var amp := 0.12
		match effect_kind:
			"pickup": freq = 880.0; amp = 0.10
			"paper": freq = 330.0; amp = 0.08
			"door": freq = lerpf(115.0, 68.0, t / effect_duration); amp = 0.16
			"knock": freq = 92.0; amp = 0.18
			"step": freq = 74.0; amp = 0.11
			"wrong": freq = 155.0; amp = 0.12
			"ritual": freq = lerpf(240.0, 720.0, t / effect_duration); amp = 0.12
		var envelope := (1.0 - t / effect_duration) * (0.7 + 0.3 * sin(t * 42.0))
		var sample := sin(effect_phase) * amp * envelope
		effect_playback.push_frame(Vector2(sample, sample))
		effect_phase += TAU * freq / 22050.0
		effect_clock += 1.0 / 22050.0

func _fill_ambient() -> void:
	if not is_instance_valid(audio_playback) or not sound_on:
		return
	var count: int = mini(audio_playback.get_frames_available(), 512)
	for i in range(count):
		var raw := randf_range(-1.0, 1.0)
		noise_state = lerpf(noise_state, raw, 0.035)
		var hiss := (raw - noise_state) * 0.10
		var rumble := sin(Time.get_ticks_msec() * 0.0007) * 0.018
		var sample := clampf(hiss + rumble, -0.22, 0.22)
		audio_playback.push_frame(Vector2(sample, sample))

func _create_player() -> void:
	player = CharacterBody3D.new()
	player.set_script(PlayerScript)
	player.game = self
	add_child(player)
	player_ray = player.get("ray") as RayCast3D
	player.position = Vector3(0, 0.1, 3.15)

func _build_room(room_name: String) -> void:
	current_room = room_name
	pickup_visuals.clear()
	flicker_lights.clear()
	if is_instance_valid(room_root):
		room_root.free()
	room_root = Node3D.new()
	room_root.name = "Room_" + room_name
	add_child(room_root)
	_build_architecture()
	match room_name:
		"前厅": _decorate_hall()
		"旧厢房": _decorate_bedroom()
		"正殿": _decorate_shrine()
	var room_label: Label = hud_layer.find_child("RoomLabel", true, false)
	room_label.text = "青溪村祠堂　·　" + room_name

func _build_architecture() -> void:
	_box(room_root, "旧木地板", Vector3(0, -0.12, 0), Vector3(14, 0.24, 10), Color("35291e"))
	_box(room_root, "后墙", Vector3(0, 2.1, -5), Vector3(14, 4.2, 0.3), Color("241b16"))
	_box(room_root, "左墙", Vector3(-7, 2.1, 0), Vector3(0.3, 4.2, 10), Color("201814"))
	_box(room_root, "右墙", Vector3(7, 2.1, 0), Vector3(0.3, 4.2, 10), Color("201814"))
	_box(room_root, "屋檐梁", Vector3(0, 4.0, -4.72), Vector3(14, 0.32, 0.42), Color("100d0b"))
	for i in range(11):
		var x := -6.0 + float(i) * 1.2
		_box(room_root, "立柱", Vector3(x, 2.0, -4.65), Vector3(0.12, 3.7, 0.16), Color("493021"))
	# Side passages are shadowed, framed openings; their interaction bodies are kept at eye level.
	_box(room_root, "窗格左", Vector3(-3.1, 2.1, -4.76), Vector3(0.07, 2.5, 0.12), Color("6b3926"), false)
	_box(room_root, "窗格右", Vector3(-2.3, 2.1, -4.76), Vector3(0.07, 2.5, 0.12), Color("6b3926"), false)
	for x in [-6.3, -4.4, 4.4, 6.3]:
		_box(room_root, "侧柱", Vector3(x, 2.0, 0), Vector3(0.13, 3.7, 9.2), Color("402a1e"), false)

func _decorate_hall() -> void:
	var offering_table := _box(room_root, "供桌", Vector3(-0.2, 0.83, -0.85), Vector3(2.5, 0.18, 0.78), Color("5b3824"))
	offering_table.set_meta("interact_id", "table")
	offering_table.set_meta("display_name", "供桌下方")
	for x in [-1.2, 0.8]: _box(room_root, "桌腿", Vector3(x, 0.4, -0.85), Vector3(0.16, 0.78, 0.68), Color("42291d"))
	_box(room_root, "香炉", Vector3(-0.2, 1.12, -0.8), Vector3(0.5, 0.32, 0.38), Color("625039"), false)
	if not key_found:
		pickup_visuals["brass_key"] = _create_brass_key_visual(Vector3(0.45, 0.95, -0.82))
	_add_light(Vector3(-0.2, 1.55, -0.8), Color("ffad58"), 0.7, 3.4)
	_add_interactable("statue", "门神像", Vector3(-4.65, 1.18, -3.3), Vector3(0.95, 1.9, 0.35), Color("67513b"))
	_box(room_root, "门神红袍", Vector3(-4.65, 0.88, -3.05), Vector3(0.78, 1.2, 0.16), Color("612b24"), false)
	_add_interactable("side_door", "偏门（厢房）", Vector3(5.35, 1.15, -3.95), Vector3(1.2, 2.2, 0.28), Color("3c2419"))
	_add_interactable("shrine_door", "正殿门", Vector3(2.0, 1.15, -4.2), Vector3(1.25, 2.2, 0.24), Color("49231e"))
	_create_paper_figure(Vector3(3.5, 0, -1.4))
	for i in range(6):
		_box(room_root, "地板缝", Vector3(-6.2 + i * 2.1, 0.012, 2.1), Vector3(1.4, 0.012, 0.012), Color("60422d"), false)

func _decorate_bedroom() -> void:
	var bed := _box(room_root, "旧床", Vector3(-2.4, 0.55, -1.2), Vector3(3.2, 0.38, 2.0), Color("513329"))
	bed.set_meta("interact_id", "bed")
	bed.set_meta("display_name", "床底")
	_box(room_root, "床褥", Vector3(-2.4, 0.79, -1.2), Vector3(2.9, 0.18, 1.75), Color("735047"), false)
	_box(room_root, "枕头", Vector3(-3.15, 0.95, -1.05), Vector3(0.8, 0.2, 0.62), Color("b5a38a"), false)
	if not thread_found:
		pickup_visuals["red_thread"] = _create_thread_visual(Vector3(-2.45, 0.14, -0.08))
	_add_interactable("mirror", "蒙红布的镜子", Vector3(2.7, 1.55, -4.5), Vector3(1.15, 2.4, 0.25), Color("79322c"))
	_box(room_root, "镜框", Vector3(2.7, 1.55, -4.35), Vector3(1.38, 2.65, 0.12), Color("67442b"), false)
	_add_interactable("return_hall", "回前厅", Vector3(5.35, 1.15, -3.95), Vector3(1.2, 2.2, 0.28), Color("382219"))
	_box(room_root, "木箱", Vector3(4.1, 0.48, 1.1), Vector3(1.25, 0.95, 0.9), Color("473123"))
	_create_paper_figure(Vector3(0.5, 0, -2.4))

func _decorate_shrine() -> void:
	_box(room_root, "神龛基座", Vector3(0, 0.8, -3.65), Vector3(4.3, 1.5, 0.65), Color("493023"))
	_box(room_root, "神龛背板", Vector3(0, 2.0, -4.35), Vector3(3.4, 2.5, 0.15), Color("5b2821"), false)
	_add_interactable("altar", "母亲的牌位", Vector3(0, 2.0, -3.8), Vector3(0.8, 1.4, 0.4), Color("c1a477"))
	if not letter_found:
		pickup_visuals["family_letter"] = _create_letter_visual(Vector3(0.58, 1.68, -3.72))
	_box(room_root, "供桌", Vector3(0, 0.82, -0.65), Vector3(3.8, 0.2, 0.9), Color("503321"))
	for i in range(3):
		var x := -1.15 + i * 1.15
		var bowl := _add_interactable("bowl", ["左侧供碗", "中央供碗", "右侧供碗"][i], Vector3(x, 1.08, -0.6), Vector3(0.42, 0.32, 0.38), Color("80613d"))
		bowl.set_meta("bowl_index", i)
		_add_light(Vector3(x, 1.42, -0.6), Color("e79043"), 0.25, 1.5)
	_add_interactable("return_hall", "回前厅", Vector3(5.35, 1.15, -3.95), Vector3(1.2, 2.2, 0.28), Color("382219"))

func _box(parent: Node, label: String, pos: Vector3, size: Vector3, tint: Color, collision := true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	parent.add_child(body)
	var mesh := BoxMesh.new()
	mesh.size = size
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _material(tint)
	body.add_child(visual)
	if collision:
		var shape := BoxShape3D.new()
		shape.size = size
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
	return body

func _add_interactable(id: String, label: String, pos: Vector3, size: Vector3, tint: Color) -> StaticBody3D:
	var body := _box(room_root, label, pos, size, tint)
	body.set_meta("interact_id", id)
	body.set_meta("display_name", label)
	return body

func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.92
	return m

func _add_visual_part(parent: Node3D, mesh: Mesh, pos: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = pos
	part.material_override = material
	parent.add_child(part)
	return part

func _create_brass_key_visual(pos: Vector3) -> Node3D:
	var item := Node3D.new()
	item.name = "铜钥匙（未拾取）"
	item.position = pos
	room_root.add_child(item)
	var brass := _material(Color("c69c4d"))
	var shaft := BoxMesh.new()
	shaft.size = Vector3(0.34, 0.026, 0.035)
	_add_visual_part(item, shaft, Vector3(0.14, 0, 0), brass)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.043
	ring.outer_radius = 0.061
	var ring_part := _add_visual_part(item, ring, Vector3(-0.075, 0.015, 0), brass)
	ring_part.rotation.x = PI / 2.0
	for x in [0.22, 0.29]:
		var tooth := BoxMesh.new()
		tooth.size = Vector3(0.026, 0.065, 0.035)
		_add_visual_part(item, tooth, Vector3(x, -0.025, 0), brass)
	return item

func _create_thread_visual(pos: Vector3) -> Node3D:
	var item := Node3D.new()
	item.name = "母亲的红线（未拾取）"
	item.position = pos
	room_root.add_child(item)
	var red := _material(Color("9d2926"))
	for i in range(5):
		var strand := BoxMesh.new()
		strand.size = Vector3(0.16, 0.012, 0.018)
		var part := _add_visual_part(item, strand, Vector3(-0.24 + i * 0.1, 0, sin(i * 1.2) * 0.045), red)
		part.rotation.y = sin(i * 1.1) * 0.14
	var coin := CylinderMesh.new()
	coin.top_radius = 0.055
	coin.bottom_radius = 0.055
	coin.height = 0.018
	_add_visual_part(item, coin, Vector3(0.34, 0.015, 0.04), _material(Color("9b7847")))
	return item

func _create_letter_visual(pos: Vector3) -> Node3D:
	var item := Node3D.new()
	item.name = "泛黄家书（未拾取）"
	item.position = pos
	room_root.add_child(item)
	var paper := BoxMesh.new()
	paper.size = Vector3(0.34, 0.48, 0.025)
	_add_visual_part(item, paper, Vector3.ZERO, _material(Color("c9b78d")))
	var ink := _material(Color("483326"))
	for i in range(4):
		var stroke := BoxMesh.new()
		stroke.size = Vector3(0.2 if i < 3 else 0.13, 0.008, 0.006)
		_add_visual_part(item, stroke, Vector3(-0.015, 0.11 - i * 0.07, 0.017), ink)
	return item

func _remove_item_visual(item_id: String) -> void:
	if pickup_visuals.has(item_id):
		var visual: Node3D = pickup_visuals[item_id]
		if is_instance_valid(visual): visual.queue_free()
		pickup_visuals.erase(item_id)

func _add_light(pos: Vector3, tint: Color, energy: float, distance: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = distance
	light.shadow_enabled = false
	room_root.add_child(light)
	flicker_lights.append(light)
	light.set_meta("base_energy", energy)
	light.set_meta("phase", randf_range(0.0, TAU))

func _update_lanterns() -> void:
	for light in flicker_lights:
		if is_instance_valid(light):
			var base: float = light.get_meta("base_energy", 0.25)
			var phase: float = light.get_meta("phase", 0.0)
			light.light_energy = base * (0.88 + 0.12 * sin(Time.get_ticks_msec() * 0.004 + phase))

func _create_paper_figure(pos: Vector3) -> void:
	var body := _box(room_root, "纸人", pos + Vector3(0, 0.72, 0), Vector3(0.34, 1.35, 0.19), Color("d0b997"), false)
	var head := _box(room_root, "纸人头", pos + Vector3(0, 1.55, 0), Vector3(0.38, 0.42, 0.2), Color("d8c5a7"), false)
	_add_light(pos + Vector3(0, 1.58, 0.16), Color("9b332d"), 0.045, 0.65)

func update_prompt(collider: Object) -> void:
	if not is_instance_valid(collider) or not collider.has_meta("display_name"):
		prompt_label.text = ""
		return
	prompt_label.text = "[ F ]  " + str(collider.get_meta("display_name"))

func _looked_at_label() -> String:
	if not is_instance_valid(player_ray): return ""
	player_ray.force_raycast_update()
	var c: Object = player_ray.get_collider() if player_ray.is_colliding() else null
	if is_instance_valid(c) and c.has_meta("display_name"):
		return str(c.get_meta("display_name"))
	return ""

func interact_target() -> void:
	if not is_instance_valid(player_ray): return
	player_ray.force_raycast_update()
	if not player_ray.is_colliding():
		_show_message("看起来没什么特别的。")
		return
	var target: Object = player_ray.get_collider()
	if not target.has_meta("interact_id"):
		_show_message("那只是旧木头。")
		return
	var id: String = target.get_meta("interact_id")
	match id:
		"table":
			if not key_found:
				play_sfx("pickup")
				key_found = true
				_remove_item_visual("brass_key")
				_add_item("brass_key")
				_add_note("供桌底下找到铜钥匙，钥匙柄刻着“厢”。")
				_set_objective("用铜钥匙打开偏门，去旧厢房看看。")
				_show_message("供桌底下摸到一把铜钥匙。香灰里像有人写过一个名字。")
			else:
				_show_message("香灰被拨成了三个字：林素娥。")
		"statue":
			if not statue_read:
				statue_read = true
				_add_note("门神脚边的纸条：先叫她的名字，再叩三下。")
				_set_objective("找出母亲的姓名，再回前厅对门神念出她的名字。")
				play_sfx("paper")
				_show_message("门神的眼睛被涂黑。纸条写着：先叫她的名字，再叩三下。")
			elif not mirror_read:
				_show_message("纸条上的名字被水渍遮住了。先去厢房查镜子。")
			elif not guardian_called:
				guardian_called = true
				guardian_knocks = 0
				_set_objective("你已叫出林素娥的名字。对门神像按 F 叩三下。")
				play_sfx("knock")
				_show_message("“林素娥。”像后传来一声很轻的应答。")
			elif not guardian_awake:
				guardian_knocks += 1
				play_sfx("knock")
				if guardian_knocks >= 3:
					guardian_awake = true
					_set_objective("门神已应。回正殿，用母亲的红线系住供碗，再按长幼献名。")
					_add_note("念出林素娥的名字后，门神应了三声。")
					_show_message("第一声、第二声、第三声。门神像背后传来木门打开的声音。")
				else:
					_set_objective("对门神像叩门：还差 %d 下。" % (3 - guardian_knocks))
					_show_message("叩。祠堂深处有东西应了一声。")
			else:
				_show_message("门神像的眼睛仍是黑的，却像在看着你。")
		"side_door":
			if armed_item_id == "brass_key":
				play_sfx("door")
				armed_item_id = ""
				_build_room("旧厢房")
				player.position = Vector3(0, 0.1, 3.15)
				_save_game()
				_show_message("铜钥匙转动。门后飘来熟悉的檀香。")
			elif key_found:
				_show_message("锁孔和铜钥匙的形状一样。打开物品栏，拿出钥匙再试。")
			else:
				_show_message("偏门锁住了。门后传来三下轻轻的敲击。")
		"shrine_door":
			if not thread_found:
				_show_message("门缝里垂下一截红线。厢房里或许有能打开它的东西。")
			else:
				play_sfx("door")
				_build_room("正殿")
				player.position = Vector3(0, 0.1, 3.15)
				_save_game()
				_show_message("正殿的红布无风自动。最末一格牌位空着。")
		"bed":
			if not thread_found:
				play_sfx("pickup")
				thread_found = true
				_remove_item_visual("red_thread")
				_add_item("red_thread")
				_add_note("床底摸到母亲的一截红线，系着褪色铜钱。")
				_set_objective("调查蒙红布的镜子，再去正殿找家书。")
				_show_message("床底有一截红线，系着褪色铜钱。你记起母亲的手。")
			else: _show_message("床板下传来三声叩击。")
		"mirror":
			if letter_found:
				mirror_read = true
				_add_note("镜后写着三个名字。母亲林素娥生于冬月初三，是家里最小的孩子。")
				_set_objective("回正殿，按家书线索完成上香仪式。")
				_show_message("镜后写着：长女春兰，次子明远，幼女素娥。")
			else: _show_message("红布后像有人在呼吸。先去找找母亲留下的家书。")
		"altar":
			if not letter_found:
				play_sfx("paper")
				letter_found = true
				_remove_item_visual("family_letter")
				_add_item("family_letter")
				_add_note("牌位后夹着一封家书：阿娘生于……冬月初三。")
				_set_objective("回厢房查看镜子，找出母亲的名字。")
				_show_message("牌位后夹着一封家书：阿娘生于……冬月初三。")
			else: _show_message("牌位上的名字是林素娥。")
		"bowl":
			var bowl_index: int = int(target.get_meta("bowl_index", -1))
			if not (thread_found and mirror_read and letter_found and statue_read and guardian_awake):
				_show_message("供碗微微颤动。名字与门神都还没有应答。")
			elif not ritual_tied:
				if armed_item_id == "red_thread":
					ritual_tied = true
					armed_item_id = ""
					_add_note("用母亲的红线系住三只供碗，供桌终于安静下来。")
					_set_objective("按长幼献名：长女在左，次子在右，幼女居中。")
					play_sfx("paper")
					_show_message("红线绕过三只供碗，像是把三个人重新系在了一起。")
				else:
					_show_message("三只供碗之间留着线槽。先在物品栏拿出母亲的红线。")
			elif not ending:
				var expected := [0, 2, 1]
				if bowl_index == expected[ritual_step]:
					ritual_step += 1
					play_sfx("knock")
					if ritual_step >= expected.size():
						ending = true
						_set_objective("天快亮了。")
						play_sfx("ritual")
						_show_message("你依长幼献上三个名字。门内有人轻声说：回家吧。", 12.0)
						_show_ending()
					else:
						_save_game()
						var names := ["长女春兰", "幼女素娥", "次子明远"]
						_show_message("你献上%s。红线轻轻绷紧。" % names[bowl_index])
				else:
					ritual_step = 0
					play_sfx("wrong")
					_set_objective("次序不对，红线松开了。重新按长幼献名：长女左、次子右、幼女中。")
					_show_message("供碗齐齐震了一下。名字次序错了，得重新开始。")
		"return_hall":
			_build_room("前厅")
			player.position = Vector3(4.8, 0.1, 2.8)
			_save_game()
			_show_message("你回到前厅。身后的门慢慢合上。")

func _set_objective(value: String) -> void:
	objective = value
	task_label.text = value
	_save_game()

func _add_note(value: String) -> void:
	if not notes.has(value):
		notes.append(value)
		_save_game()
		if note_panel.visible:
			var body: Label = note_panel.find_child("NotesBody", true, false)
			body.text = "\n".join(notes)

func _show_message(value: String, seconds := 4.5) -> void:
	message_label.text = value
	message_timer = seconds

func _show_ending() -> void:
	_save_game()
	if is_instance_valid(ending_layer): ending_layer.queue_free()
	playing = false
	modal_open = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ending_layer = Control.new()
	ending_layer.name = "EndingOverlay"
	ending_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_layer.add_child(ending_layer)
	var shade := ColorRect.new()
	shade.name = "EndingShade"
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.015, 0.012, 0.01, 0.87)
	ending_layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ending_layer.add_child(center)
	var stack := VBoxContainer.new()
	center.add_child(stack)
	var title := _label("门开了，天快亮了。", Vector2.ZERO, 34, Color("e1cba2"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(title)
	var sub := _label("雨停以后，门外的纸人都转过了身。", Vector2.ZERO, 17, Color("c2b297"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(sub)
	var back := _menu_button("回到标题")
	back.pressed.connect(show_title)
	stack.add_child(back)

