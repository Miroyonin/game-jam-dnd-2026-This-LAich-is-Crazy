class_name ExtrasMenu
extends Control

## Окно «Дополнительно» (Extras Menu) в главном меню.
## Содержит 3 вкладки:
## 1. Бестиарий (Bestiary): сетка голов существ в стиле Risk of Rain + подробное досье с повадками и контрмерами.
## 2. Авторы (Credits): Discord ники и роли разработчиков проекта.
## 3. Ассеты (Assets): информация об оригинальной графике/музыке джема и кликабельные ссылки на Freesound.

signal back_pressed

enum Tab { BESTIARY, CREDITS, ASSETS }

var _current_tab: Tab = Tab.BESTIARY
var _selected_monster_idx: int = 0

const BESTIARY_DATA: Array[Dictionary] = [
	{
		"id": "stalker",
		"key_prefix": "bestiary_stalker_",
		"name_ru": "СТАЛКЕР",
		"name_en": "STALKER",
		"code_ru": "ОБРАЗЕЦ #01 // НАЗЕМНЫЙ ХИЩНИК",
		"code_en": "SPECIMEN #01 // GROUND PREDATOR",
		"head_texture": "res://scenes/environment/Enemies/dear_head.png",
		"desc_ru": "Опасный прямолинейный хищник с биолюминесцентным глазом, охотящийся в плотных зарослях биомассы. Продвигается по радиальным кольцам прямо к каюте.",
		"desc_en": "Dangerous quadruped predator with a piercing bioluminescent eye tracking the camera. Stalks through deep biomass directly toward the cabin.",
		"behavior_ru": "Появляется на дальнем периметре и перемещается по секторам. При выходе на ближний рубеж начинает яростно крушить обшивку бункера.",
		"behavior_en": "Spawns at outer perimeter and traverses sectors. Attacks cabin hull upon breaching the perimeter.",
		"counter_ru": "Своевременный разряд внешней вспышки (FLASH / Пробел), когда существо выходит на дистанцию удара или удерживается в центре кадра.",
		"counter_en": "Discharge the high-voltage Flash (Spacebar) when it reaches strike distance or is centered in the optical reticle."
	},
	{
		"id": "stealther",
		"key_prefix": "bestiary_stealther_",
		"name_ru": "СКРЫТНИК",
		"name_en": "STEALTHER",
		"code_ru": "ОБРАЗЕЦ #02 // ОПТИЧЕСКИЙ ФАНТОМ",
		"code_en": "SPECIMEN #02 // OPTICAL PHANTOM",
		"head_texture": "res://scenes/environment/Enemies/Spectra_head.png",
		"desc_ru": "Аномальная фантомная сущность, искажающая видимый спектр света. Практически не различима невооруженным глазом в обычном режиме камеры.",
		"desc_en": "Anomalous phantom entity bending ambient light waves. Virtually invisible in standard optical CCTV camera mode.",
		"behavior_ru": "Бесшумно скользит сквозь укрытия биомассы. Полностью сбрасывает оптический камуфляж только в непосредственной близости от бункера.",
		"behavior_en": "Silently glides through cover. Completely deactivates active camouflage only upon stepping onto the close apron.",
		"counter_ru": "Переключение в инфракрасный тепловизор (IR THERMAL / Рубильник или E). В тепловом спектре тепловая сигнатура Скрытника видна сквозь любые заросли.",
		"counter_en": "Engage IR Thermal FLIR mode (Mode Lever or E). In thermal infrared, its heat signature shines brightly through all foliage."
	},
	{
		"id": "mouth",
		"key_prefix": "bestiary_mouth_",
		"name_ru": "ПАСТЬ",
		"name_en": "MOUTH",
		"code_ru": "ОБРАЗЕЦ #03 // РАЗРУШИТЕЛЬ ОБШИВКИ",
		"code_en": "SPECIMEN #03 // HULL BREAKER",
		"head_texture": "res://scenes/environment/Enemies/Mouth_head.png",
		"desc_ru": "Тяжелый массивный мутант с гипертрофированной челюстной структурой, способной прокусить композитную броню упавшего космолета.",
		"desc_en": "Massive predator with overgrown razor-sharp jaws capable of crushing reinforced starship hull armor.",
		"behavior_ru": "Продвигается напрямик к бункеру, игнорируя отвлекающие маневры. Наносит сокрушительный структурный урон при прорыве к корпусу.",
		"behavior_en": "Aggressively advances along radial vectors to deal devastating structural damage at close range.",
		"counter_ru": "Заблаговременное обнаружение по акустическому радару и упреждающий световой удар Flash до пробития брони.",
		"counter_en": "Early acoustic radar tracking and preemptive Flash countermeasure before it breaches cabin integrity."
	},
	{
		"id": "watcher",
		"key_prefix": "bestiary_watcher_",
		"name_ru": "СМОТРЯЩИЙ",
		"name_en": "WATCHER",
		"code_ru": "ОБРАЗЕЦ #04 // ПСИ-МОНОЛИТ",
		"code_en": "SPECIMEN #04 // PSY-MONOLITH",
		"head_texture": "res://scenes/environment/Enemies/Ghosty_head.png",
		"desc_ru": "Колоссальный 11-метровый монолит, возвышающийся над кронами леса на дальних рубежах. Никогда не нападает на обшивку в рукопашную.",
		"desc_en": "Colossal 11-meter monolith towering over the tree canopy on outer boundaries. Never attacks the physical hull directly.",
		"behavior_ru": "Фиксирует смертоносный зрительный контакт с объективом камеры. Магнитит камеру к своим глазам и вызывает критические перегрузки электроники бункера.",
		"behavior_en": "Locks a hypnotic gaze onto the camera lens, magnetically steering aim and escalating CRT distortion to blackout.",
		"counter_ru": "Немедленно отвести камеру в сторону (разорвать зрительный контакт), либо опустить рубильник питания (BLACKOUT BREAKER) для полного гашения систем.",
		"counter_en": "Quickly steer camera away to break eye contact, or pull the Blackout Breaker lever down to cut all cabin electronics."
	}
]

const CREDITS_DATA: Array[Dictionary] = [
	{
		"discord": "mrsamovar",
		"handle": "(miroyonin_tan)",
		"role_ru": "Код, звуки, музыка",
		"role_en": "Code, Sound Design, Music",
		"tag": "CODE & AUDIO"
	},
	{
		"discord": "jeriko208",
		"handle": "(jerodewulf)",
		"role_ru": "Интерфейсы, спрайты, текстуры, анимации",
		"role_en": "UI/UX, Sprites, Textures, Animations",
		"tag": "2D ART & UI"
	},
	{
		"discord": "dragonmary0_0_99804",
		"handle": "(DragonMary)",
		"role_ru": "Декорации, спрайты противников",
		"role_en": "Environment Props, Enemy Sprites",
		"tag": "CREATURE ART"
	},
	{
		"discord": "dominik_127",
		"handle": "(DreadDominik)",
		"role_ru": "3D-моделирование",
		"role_en": "3D Modeling",
		"tag": "3D ART"
	}
]

const FREESOUND_ASSETS: Array[Dictionary] = [
	{"name_ru": "Генератор", "name_en": "Generator", "url": "https://freesound.org/people/solowiej/sounds/91210/"},
	{"name_ru": "Сервопривод камеры", "name_en": "Camera Servo", "url": "https://freesound.org/people/Headphaze/sounds/696766/"},
	{"name_ru": "Рычаг", "name_en": "Lever Switch", "url": "https://freesound.org/people/sprinkleCipher/sounds/752755/"},
	{"name_ru": "Ambient knocking", "name_en": "Ambient knocking", "url": "https://freesound.org/people/flojo92/sounds/131156/"},
	{"name_ru": "Light beam (Вспышка)", "name_en": "Light beam (Flash)", "url": "https://freesound.org/people/Jorgemaca/sounds/773049/"},
	{"name_ru": "Радар", "name_en": "Radar Ping", "url": "https://freesound.org/people/SamsterBirdies/sounds/539957/"},
	{"name_ru": "Крушение", "name_en": "Crush Impact", "url": "https://freesound.org/people/mikhalin1992/sounds/668549/"},
	{"name_ru": "Звон в ушах", "name_en": "Ear Tinnitus / Stun", "url": "https://freesound.org/people/dbdarby/sounds/365956/"},
	{"name_ru": "Аллерт (Предупреждение)", "name_en": "Aware Alert", "url": "https://freesound.org/people/newlocknew/sounds/808524/"},
	{"name_ru": "Интерфейс", "name_en": "Interface Click", "url": "https://freesound.org/people/oussamaben/sounds/514833/"},
	{"name_ru": "Удар по металлу", "name_en": "Metal Impact 1", "url": "https://freesound.org/people/newagesoup/sounds/337874/"},
	{"name_ru": "Ещё удар по металлу", "name_en": "Metal Impact 2", "url": "https://freesound.org/people/qubodup/sounds/448947/"},
	{"name_ru": "Метал пайп", "name_en": "Metal Pipe Crash", "url": "https://freesound.org/people/747_Atlas777/sounds/876502/"},
	{"name_ru": "Скрежет металла", "name_en": "Hull Scrape", "url": "https://freesound.org/people/humanoide9000/sounds/328529/"},
	{"name_ru": "Рычание монстра", "name_en": "Monster Growl", "url": "https://freesound.org/people/MeijstroAudio/sounds/531500/"},
	{"name_ru": "Whisper (Шёпот)", "name_en": "Whisper", "url": "https://freesound.org/people/IanStarGem/sounds/341841/"},
	{"name_ru": "Purr (Урчание)", "name_en": "Purr", "url": "https://freesound.org/people/SophieMezaM/sounds/446023/"}
]

@onready var title_label: Label = %TitleLabel
@onready var tab_bestiary_btn: Button = %TabBestiaryBtn
@onready var tab_credits_btn: Button = %TabCreditsBtn
@onready var tab_assets_btn: Button = %TabAssetsBtn
@onready var back_button: SonnesteinButton = %BackButton

@onready var bestiary_view: Control = %BestiaryView
@onready var credits_view: Control = %CreditsView
@onready var assets_view: Control = %AssetsView

# Элементы бестиария
@onready var grid_title_label: Label = %GridTitle
@onready var bestiary_grid: GridContainer = %BestiaryGrid
@onready var beast_preview_rect: TextureRect = %BeastPreviewRect
@onready var beast_name_label: Label = %BeastNameLabel
@onready var beast_code_label: Label = %BeastCodeLabel
@onready var desc_header_label: Label = %DescHeader
@onready var beast_desc_label: Label = %BeastDescLabel
@onready var behavior_header_label: Label = %BehaviorHeader
@onready var beast_behavior_label: Label = %BeastBehaviorLabel
@onready var counter_header_label: Label = %CounterHeader
@onready var beast_counter_label: Label = %BeastCounterLabel

# Элементы авторов
@onready var credits_container: VBoxContainer = %CreditsContainer

# Элементы ассетов
@onready var assets_graphics_label: Label = %AssetsGraphicsLabel
@onready var assets_music_label: Label = %AssetsMusicLabel
@onready var assets_fonts_label: Label = %AssetsFontsLabel
@onready var assets_sfx_title_label: Label = %AssetsSfxTitleLabel
@onready var assets_links_container: VBoxContainer = %AssetsLinksContainer

var _bestiary_buttons: Array[Button] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	if PaletteManager:
		PaletteManager.palette_changed.connect(_on_palette_changed)
		PaletteManager.apply_to_object(self)

	if LocalizationManager:
		LocalizationManager.language_changed.connect(_on_language_changed)

	_setup_tab_buttons()
	_setup_bestiary_grid()
	_setup_credits_view()
	_setup_assets_view()

	if back_button:
		back_button.pressed.connect(_on_back_pressed)

	_apply_localization()
	_switch_tab(Tab.BESTIARY)
	_select_monster(0)


func _exit_tree() -> void:
	if PaletteManager and PaletteManager.palette_changed.is_connected(_on_palette_changed):
		PaletteManager.palette_changed.disconnect(_on_palette_changed)
	if LocalizationManager and LocalizationManager.language_changed.is_connected(_on_language_changed):
		LocalizationManager.language_changed.disconnect(_on_language_changed)


func _setup_tab_buttons() -> void:
	if tab_bestiary_btn:
		tab_bestiary_btn.pressed.connect(func() -> void: _switch_tab(Tab.BESTIARY))
	if tab_credits_btn:
		tab_credits_btn.pressed.connect(func() -> void: _switch_tab(Tab.CREDITS))
	if tab_assets_btn:
		tab_assets_btn.pressed.connect(func() -> void: _switch_tab(Tab.ASSETS))


func _setup_bestiary_grid() -> void:
	if not bestiary_grid:
		return

	# Очищаем временные дочерние ноды
	for child in bestiary_grid.get_children():
		child.queue_free()
	_bestiary_buttons.clear()

	for i in range(BESTIARY_DATA.size()):
		var data: Dictionary = BESTIARY_DATA[i]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(88.0, 88.0)
		btn.expand_icon = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		btn.focus_mode = Control.FOCUS_NONE

		var tex_path: String = data.get("head_texture", "")
		if ResourceLoader.exists(tex_path):
			btn.icon = load(tex_path) as Texture2D

		# Стилизация кнопки-ячейки
		var style_normal := StyleBoxFlat.new()
		style_normal.bg_color = Color(0.06, 0.08, 0.10, 0.85)
		style_normal.border_color = Color(0.25, 0.35, 0.40, 0.7)
		style_normal.set_border_width_all(2)
		style_normal.set_corner_radius_all(4)

		var style_hover := StyleBoxFlat.new()
		style_hover.bg_color = Color(0.12, 0.16, 0.20, 0.95)
		style_hover.border_color = Color(0.9, 0.95, 1.0, 0.9)
		style_hover.set_border_width_all(2)
		style_hover.set_corner_radius_all(4)

		var style_pressed := StyleBoxFlat.new()
		style_pressed.bg_color = Color(0.18, 0.24, 0.28, 1.0)
		style_pressed.border_color = Color(0.3, 0.95, 0.5, 1.0)
		style_pressed.set_border_width_all(3)
		style_pressed.set_corner_radius_all(4)

		btn.add_theme_stylebox_override("normal", style_normal)
		btn.add_theme_stylebox_override("hover", style_hover)
		btn.add_theme_stylebox_override("pressed", style_pressed)

		var idx: int = i
		btn.pressed.connect(func() -> void: _select_monster(idx))
		bestiary_grid.add_child(btn)
		_bestiary_buttons.append(btn)


func _select_monster(idx: int) -> void:
	if idx < 0 or idx >= BESTIARY_DATA.size():
		return
	_selected_monster_idx = idx
	_update_bestiary_details()

	# Подсветка активной кнопки в сетке
	for i in range(_bestiary_buttons.size()):
		var b: Button = _bestiary_buttons[i]
		if not is_instance_valid(b):
			continue
		var style: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
		if i == _selected_monster_idx:
			var accent_col: Color = PaletteManager.current_accent_color if PaletteManager else Color(0.3, 0.95, 0.5)
			style.border_color = accent_col
			style.set_border_width_all(3)
			style.bg_color = Color(accent_col.r * 0.15, accent_col.g * 0.15, accent_col.b * 0.15, 0.9)
		else:
			style.border_color = Color(0.25, 0.35, 0.40, 0.7)
			style.set_border_width_all(2)
			style.bg_color = Color(0.06, 0.08, 0.10, 0.85)
		b.add_theme_stylebox_override("normal", style)


func _update_bestiary_details() -> void:
	if _selected_monster_idx < 0 or _selected_monster_idx >= BESTIARY_DATA.size():
		return

	var is_ru: bool = LocalizationManager.is_russian() if LocalizationManager else true
	var d: Dictionary = BESTIARY_DATA[_selected_monster_idx]
	var prefix: String = d.get("key_prefix", "")

	if beast_preview_rect:
		var tex_path: String = d.get("head_texture", "")
		if ResourceLoader.exists(tex_path):
			beast_preview_rect.texture = load(tex_path) as Texture2D

	if beast_name_label:
		if LocalizationManager and LocalizationManager.TRANSLATIONS.has(prefix + "name"):
			beast_name_label.text = LocalizationManager.get_text(prefix + "name")
		else:
			beast_name_label.text = d.get("name_ru", "") if is_ru else d.get("name_en", "")

	if beast_code_label:
		if LocalizationManager and LocalizationManager.TRANSLATIONS.has(prefix + "code"):
			beast_code_label.text = LocalizationManager.get_text(prefix + "code")
		else:
			beast_code_label.text = d.get("code_ru", "") if is_ru else d.get("code_en", "")

	if beast_desc_label:
		if LocalizationManager and LocalizationManager.TRANSLATIONS.has(prefix + "desc"):
			beast_desc_label.text = LocalizationManager.get_text(prefix + "desc")
		else:
			beast_desc_label.text = d.get("desc_ru", "") if is_ru else d.get("desc_en", "")

	if beast_behavior_label:
		if LocalizationManager and LocalizationManager.TRANSLATIONS.has(prefix + "behavior"):
			beast_behavior_label.text = LocalizationManager.get_text(prefix + "behavior")
		else:
			beast_behavior_label.text = d.get("behavior_ru", "") if is_ru else d.get("behavior_en", "")

	if beast_counter_label:
		if LocalizationManager and LocalizationManager.TRANSLATIONS.has(prefix + "counter"):
			beast_counter_label.text = LocalizationManager.get_text(prefix + "counter")
		else:
			beast_counter_label.text = d.get("counter_ru", "") if is_ru else d.get("counter_en", "")


func _setup_credits_view() -> void:
	if not credits_container:
		return

	for child in credits_container.get_children():
		child.queue_free()

	var is_ru: bool = LocalizationManager.is_russian() if LocalizationManager else true

	for c in CREDITS_DATA:
		var panel := PanelContainer.new()
		var pstyle := StyleBoxFlat.new()
		pstyle.bg_color = Color(0.05, 0.07, 0.09, 0.75)
		pstyle.border_color = Color(0.2, 0.3, 0.38, 0.6)
		pstyle.set_border_width_all(1)
		pstyle.set_corner_radius_all(4)
		pstyle.content_margin_left = 16.0
		pstyle.content_margin_right = 16.0
		pstyle.content_margin_top = 10.0
		pstyle.content_margin_bottom = 10.0
		panel.add_theme_stylebox_override("panel", pstyle)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 16)
		panel.add_child(hbox)

		var tag_lbl := Label.new()
		tag_lbl.text = "[" + c.get("tag", "") + "]"
		tag_lbl.custom_minimum_size = Vector2(130.0, 0.0)
		tag_lbl.add_theme_color_override("font_color", Color(0.3, 0.95, 0.55))
		tag_lbl.add_theme_font_size_override("font_size", 20)
		hbox.add_child(tag_lbl)

		var vbox := VBoxContainer.new()
		vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(vbox)

		var name_lbl := Label.new()
		name_lbl.text = c.get("discord", "") + " " + c.get("handle", "")
		name_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85))
		name_lbl.add_theme_font_size_override("font_size", 22)
		vbox.add_child(name_lbl)

		var role_lbl := Label.new()
		role_lbl.text = c.get("role_ru", "") if is_ru else c.get("role_en", "")
		role_lbl.add_theme_color_override("font_color", Color(0.75, 0.82, 0.88, 0.85))
		role_lbl.add_theme_font_size_override("font_size", 18)
		vbox.add_child(role_lbl)

		credits_container.add_child(panel)


func _setup_assets_view() -> void:
	if not assets_links_container:
		return

	for child in assets_links_container.get_children():
		child.queue_free()

	var is_ru: bool = LocalizationManager.is_russian() if LocalizationManager else true

	for sfx in FREESOUND_ASSETS:
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 14)

		var name_lbl := Label.new()
		name_lbl.text = sfx.get("name_ru", "") if is_ru else sfx.get("name_en", "")
		name_lbl.custom_minimum_size = Vector2(210.0, 0.0)
		name_lbl.add_theme_color_override("font_color", Color(0.85, 0.9, 0.95))
		name_lbl.add_theme_font_size_override("font_size", 18)
		hbox.add_child(name_lbl)

		var link_btn := Button.new()
		var url_str: String = sfx.get("url", "")
		link_btn.text = url_str
		link_btn.flat = true
		link_btn.focus_mode = Control.FOCUS_NONE
		link_btn.add_theme_color_override("font_color", Color(0.3, 0.8, 1.0))
		link_btn.add_theme_color_override("font_hover_color", Color(0.6, 1.0, 0.7))
		link_btn.add_theme_font_size_override("font_size", 16)
		link_btn.pressed.connect(func() -> void: OS.shell_open(url_str))
		hbox.add_child(link_btn)

		assets_links_container.add_child(hbox)


func _switch_tab(tab: Tab) -> void:
	_current_tab = tab

	if bestiary_view:
		bestiary_view.visible = (tab == Tab.BESTIARY)
	if credits_view:
		credits_view.visible = (tab == Tab.CREDITS)
	if assets_view:
		assets_view.visible = (tab == Tab.ASSETS)

	_update_tab_buttons_visuals()


func _update_tab_buttons_visuals() -> void:
	var accent_col: Color = PaletteManager.current_accent_color if PaletteManager else Color(0.3, 0.95, 0.5)

	var tabs: Array[Button] = [tab_bestiary_btn, tab_credits_btn, tab_assets_btn]
	for i in range(tabs.size()):
		var b: Button = tabs[i]
		if not b:
			continue
		var is_active: bool = (i == int(_current_tab))
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(3)
		style.content_margin_left = 16.0
		style.content_margin_right = 16.0
		style.content_margin_top = 6.0
		style.content_margin_bottom = 6.0

		if is_active:
			style.bg_color = Color(accent_col.r * 0.25, accent_col.g * 0.25, accent_col.b * 0.25, 0.95)
			style.border_color = accent_col
			style.set_border_width_all(2)
			b.add_theme_color_override("font_color", accent_col)
		else:
			style.bg_color = Color(0.08, 0.1, 0.12, 0.7)
			style.border_color = Color(0.2, 0.28, 0.35, 0.5)
			style.set_border_width_all(1)
			b.add_theme_color_override("font_color", Color(0.7, 0.78, 0.85, 0.7))

		b.add_theme_stylebox_override("normal", style)
		b.add_theme_stylebox_override("hover", style)
		b.add_theme_stylebox_override("pressed", style)


func _on_palette_changed(accent: Color, _normal: Color, _c: int, _a: int, _b: int) -> void:
	_update_tab_buttons_visuals()
	_select_monster(_selected_monster_idx)
	if back_button:
		back_button.border_active_color = accent


func _on_language_changed(_new_lang: int) -> void:
	_apply_localization()


func _apply_localization() -> void:
	if not LocalizationManager:
		return
	if title_label:
		title_label.text = LocalizationManager.get_text("extras_title")
	if tab_bestiary_btn:
		tab_bestiary_btn.text = LocalizationManager.get_text("extras_tab_bestiary")
	if tab_credits_btn:
		tab_credits_btn.text = LocalizationManager.get_text("extras_tab_credits")
	if tab_assets_btn:
		tab_assets_btn.text = LocalizationManager.get_text("extras_tab_assets")
	if back_button:
		back_button.button_text = LocalizationManager.get_text("settings_back")

	if grid_title_label:
		grid_title_label.text = LocalizationManager.get_text("extras_beast_grid_title")
	if desc_header_label:
		desc_header_label.text = LocalizationManager.get_text("extras_beast_desc_header")
	if behavior_header_label:
		behavior_header_label.text = LocalizationManager.get_text("extras_beast_behavior_header")
	if counter_header_label:
		counter_header_label.text = LocalizationManager.get_text("extras_beast_counter_header")

	if assets_graphics_label:
		assets_graphics_label.text = LocalizationManager.get_text("extras_assets_graphics")
	if assets_music_label:
		assets_music_label.text = LocalizationManager.get_text("extras_assets_music")
	if assets_fonts_label:
		assets_fonts_label.text = LocalizationManager.get_text("extras_assets_fonts")
	if assets_sfx_title_label:
		assets_sfx_title_label.text = LocalizationManager.get_text("extras_assets_sfx_title")

	_update_bestiary_details()
	_setup_credits_view()
	_setup_assets_view()


func _on_back_pressed() -> void:
	visible = false
	back_pressed.emit()
