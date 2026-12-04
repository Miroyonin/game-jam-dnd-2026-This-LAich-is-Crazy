# Update_to_v1.13.0: Единый Директор Кат-сцен (`CBCutsceneDirector`) — Мастер-спецификация для Оркестратора

> **Назначение документа:** Подробная архитектурная и инженерная спецификация для оркестратора (**Neon**), на базе которой он формирует изолированные задачи в `.agents/tmp_task.md` для внешнего исполнителя **`/dsh-worker`** (`opencode run` / `deepseek-v4.1-flash`).
> **Главная проблема, которую закрывает патч:** Рассинхрон камеры, позиции Лича и облачного текста в кат-сценах (пример: перед Мостом Лич остаётся на боковой орбите `WEST`/`EAST`, камера фокусируется на пустом месте, а Лич говорит из-за кадра без мимики и челюсти).

---

## 0. Критические факты из реального рига художника (`CBLichVisuals`)

Оркестратор **обязан** включать эти ограничения в промпт каждого воркера, работающего с Личом или камерой — именно здесь воркеры чаще всего ошибаются:

1. **Точный словарь текстур головы (`_head_textures`):**
   * Фронтальные эмоции — строго 4 ключа: `"idle"`, `"happy"`, `"curious"`, `"angry"`.
   * Боковые ракурсы — `"leftside"`, `"rightside"`.
   * **Любое выдуманное имя эмоции** (например, `"smug"`, `"rage"`) в `CBLichVisuals` тихо сбрасывается в `"idle"`. Режиссёр обязан маппить эмоции строго на эти 4 ключа + процедурный оверлей `"glitch"`.
2. **Челюсть и эмоции работают ТОЛЬКО при `side_name == "front"`:**
   * В `CBLichVisuals.update_lich_rig()` при `side_name != "front"` (`"left"` или `"right"`) принудительно скрывается `JawSprite` (`jaw_inst.visible = false`), скрывается `MantleBackSprite`, а текстура головы подменяется на `"leftside"`/`"rightside"`.
   * **Следствие:** во время любой реплики Лича в кат-сцене (если не указан явный флаг `allow_side_talk: true`) режиссёр обязан перевести Лича в фронтальный слот (`CENTER_NORTH` или `CLOSE_FRONT`) и зафиксировать `side_name = "front"`.
3. **Готовый узел якоря головы (`HeadAnchor`):**
   * В иерархии `create_lich_rig()` уже существует `LichBody/SpriteRig/HeadAnchor` (`Node3D`).
   * **Запрещено** хардкодить магические смещения для камеры и облачка текста: мировой якорь лица всегда берётся из `head_anchor.global_position`.
4. **Готовый параметр челюсти (`jaw_open: float`):**
   * `CBLichVisuals.update_lich_rig()` уже принимает `jaw_open` в диапазоне `0.0 .. 1.0` и двигает `JawSprite.position.y`. Отдельную анимацию/кости для челюсти создавать нельзя — достаточно подавать импульсы от побуквенной печати / `CBLichVoice`.
5. **Точный словарь анимаций рук (`_hand_anims`):**
   * Строго 5 боевых/режиссёрских ключей: `"idle"`, `"telekinesis"`, `"summon"`, `"deformation"`, `"smash"` (плюс автоматические `"idle_leftside"` / `"idle_rightside"` внутри `CBLichVisuals`).
6. **Обязательная передача живого `cam_yaw_deg`:**
   * В `update_lich_rig()` наклон и поворот билборда рассчитываются как `Vector3(LICH_TILT_DEG, cam_yaw_deg - body.rotation_degrees.y, 0.0)`. Если кат-сцена крутит угол камеры (`angle_offset_deg`), `CBLichPresence3D` обязан каждый кадр брать реальный `camera.global_rotation_degrees.y`, иначе 2.5D-спрайт повернётся ребром и станет плоской полоской.
7. **Готовый параметр шейдера для глитча (`u_white_glow_strength`):**
   * Материалы торса, головы и рук уже используют `cb_lich_sprite.gdshader` с uniform `u_white_glow_strength`. Режим `"glitch"` делается без новых текстур художника (через мерцание голов `"angry"`/`"curious"`/`"idle"` + микро-джиттер `SpriteRig.position.x` + пульсацию `u_white_glow_strength`).

---

## 1. Инструкция для Оркестратора (Neon): Шаг 0 и Защита от ошибок воркеров

### 1.1. Обязательный Шаг 0 (Read-Only разведка до запуска `/dsh-worker`)
Перед генерацией `.agents/tmp_task.md` для Тикетов 1–5 оркестратор должен **прочитать** (без редактирования!) актуальные сигнатуры и имена полей в 5 файлах репозитория:
1. `scripts/presentation/cb_lich_presence_3d.gd` — как хранятся `body`, `left_hand`, `right_hand`, `side_name`, `emotion`, `jaw_open`, `sync_pose_from_state()`, как вычисляется позиция орбиты.
2. `scripts/presentation/cb_stage_director.gd` — какие 2D-элементы уже есть (шторки, прожектор, облачко речи, голос, твины).
3. `scripts/presentation/cb_master_controller.gd` — как управляется `Camera3D` (базовые `size`, углы, `follow_hero`, `CameraSide`) и где запускаются кат-сцены (особенно сцена перед Мостом, Обвал в Темницу, интро Босса).
4. `scripts/presentation/cb_lich_voice.gd` — точная сигнатура воспроизведения блипов и доступные регистры (`MOCKING`, `ANNOYED`, `DRAMATIC`, `WHISPER`).
5. `scripts/presentation/cb_arena_view_3d.gd` (или `cb_board_view_3d.gd`) — как получить мировую позицию клетки `grid_to_world(cell)` и визуальную позицию героя.

**Правило передачи в `.agents/tmp_task.md`:** В каждый тикет воркеру вставлять **выписку реальных сигнатур** затронутых методов, чтобы воркер не угадывал имена переменных.

### 1.2. Чек-лист типовых ошибок воркера (вставлять в каждый тикет как блок `ANTI-PITFALLS`)
* **Не дублировать систему кат-сцен:** расширять/структурировать существующий `CBStageDirector` и вынести чистый проигрыватель тактов `CBCutsceneDirector` в `scripts/presentation/`, а не создавать параллельный конкурирующий `CanvasLayer`.
* **Не использовать сырые `await get_tree().create_timer()` в цепочках кат-сцены:** все шаги и твины обязаны проверяться по счётчику `_run_token: int`. При `skip_cutscene()` или `stop_cutscene()` токен инкрементируется, все активные твины убиваются через `if is_instance_valid(t): t.kill()`.
* **Не ломать `PROJECTION_ORTHOGONAL`:** камера в кат-сценах всегда остаётся ортогональной; масштабирование делается строго через `camera.size`, а смена ракурса — через плавный оффсет углов `yaw`/`pitch` вокруг якоря.
* **Гарантированное снятие Stage Lock:** выход по завершению, по Skip или по рестарту (`R`) обязан проходить через единый `_cleanup_cutscene_locks()`, который возвращает `director_override = false` на Личе и камере и разблокирует `CBInputGateway`.
* **Защита проекции 3D → 2D:** перед `camera.unproject_position(world_pos)` всегда проверять `camera.is_position_behind(world_pos)`.
* **Не трогать `scripts/core/` без крайней нужды:** вся режиссура, камера, эмоции и облачко живут строго в `scripts/presentation/`. В `scripts/core/` запрещены `Node`, `SceneTree`, `Control`, `Camera3D`.
* **Headless-безопасность:** при запуске через `godot --headless` проверять `camera != null and is_instance_valid(camera)` и размер viewport `vp.x > 0 and vp.y > 0`, чтобы автотесты не падали с `Nil` или делением на ноль.

---

## 2. Детальная архитектура 5 подсистем

### 2.1. Актёрский API на `CBLichPresence3D` (Позиция + Поза + Мимика + Челюсть)

**Механизм Stage Lock:**
* Добавить флаг `var director_override: bool = false`.
* Пока `director_override == true`:
  * Геймплейные автообновления (`sync_pose_from_state()`, авто-перелёты по `state.lich_perch_side`, геймплейная смена эмоции по `CBLichMind.Mood`) **игнорируются** (ранний `return`).
  * В `_process(delta)` **продолжают** работать: инкремент `_anim_time`, затухание `_jaw_open`, процедурный эффект `"glitch"` (если активен), живое чтение `cam_yaw_deg` от активной камеры и финальный вызов `CBLichVisuals.update_lich_rig(...)`.

**Якоря для камеры и облачка (Single Source of Truth):**
* `func get_face_anchor_world_pos() -> Vector3`:
  * Ищет `body.get_node_or_null("SpriteRig/HeadAnchor")`. Если валиден — возвращает `head_anchor.global_position`.
  * Фоллбэк: `body.global_position + Vector3(0.0, 2.2, 0.0)`.
* `func get_speech_anchor_world_pos() -> Vector3`:
  * Возвращает `get_face_anchor_world_pos() + Vector3(0.0, 1.35, 0.0)` (выше головы и `SantaHat`, чтобы облачко не перекрывало глаза и челюсть).

**Постановка в именованные слоты (`stage_at`):**
* `func set_director_stage_slot(slot_name: String, anchor_world_center: Vector3, duration: float = 0.4) -> Tween`
* Координаты слота вычисляются **относительно `anchor_world_center`** (центр текущей доски или позиция героя/сцены, переданные режиссёром) и базового базиса камеры — никаких захардкоженных глобальных `(0, 0, -5)`:
  * `"CENTER_NORTH"` — прямо над/за северным краем фокуса (на той же высоте, что и стандартная северная позиция), принудительно `side_name = "front"`.
  * `"CLOSE_FRONT"` — чуть ближе к центру и ниже по Y (эффект нависания/угрозы), принудительно `side_name = "front"`.
  * `"LEFT_FLANK"` — слева от фокуса, `side_name = "left"`.
  * `"RIGHT_FLANK"` — справа от фокуса, `side_name = "right"`.
  * `"HIDDEN_VOID"` — отход вверх-назад за кромку кадра.
* Если `duration <= 0.0`, позиция, `side_name` и базовые позы рук выставляются мгновенно (нужно для Skip и тестов).
* **Важно:** при переходе в `"CENTER_NORTH"` или `"CLOSE_FRONT"` переключение `side_name = "front"` происходит **сразу** (или на 30% пути твина), чтобы лицо и челюсть были видны ещё до окончания перелёта.

**Эмоции и глитч (`set_director_emotion`):**
* `func set_director_emotion(emotion_name: String) -> void`
* Таблица нормализации:
  * `"idle"`, `"neutral"`, `""` → `_director_emotion = "idle"`, `_glitch_active = false`
  * `"happy"`, `"smug"`, `"amused"` → `_director_emotion = "happy"`, `_glitch_active = false`
  * `"curious"`, `"observe"` → `_director_emotion = "curious"`, `_glitch_active = false`
  * `"angry"`, `"annoyed"`, `"rage"` → `_director_emotion = "angry"`, `_glitch_active = false`
  * `"glitch"` → `_glitch_active = true`, `_glitch_timer = 0.0`
* При `_glitch_active == true` в `_process(delta)`:
  * Каждые `0.08` сек случайно (или циклично по массиву `["angry", "curious", "idle"]`) переключается отображаемый ключ головы.
  * `SpriteRig.position.x` получает кратковременный сдвиг `±0.09` (при выключении `_glitch_active` сбрасывается строго в `0.0`!).
  * На `HeadSprite` и `TorsoSprite` шейдерный `u_white_glow_strength` пульсирует до `1.1` (при выключении сбрасывается строго в базовые `0.38` / `0.42`).

**Челюсть (Авто-мимика речи):**
* `func pulse_jaw(strength: float = 1.0) -> void`:
  * Устанавливает `_jaw_open = clampf(maxf(_jaw_open, strength), 0.0, 1.0)`.
* `func close_jaw() -> void`:
  * Мгновенно `_jaw_open = 0.0`.
* В `_process(delta)`: `_jaw_open = move_toward(_jaw_open, 0.0, delta * 5.8)`.

**Руки (`set_director_hands`):**
* `func set_director_hands(left_anim: String = "idle", right_anim: String = "idle", hand_mode: String = "DEFAULT", target_world_pos: Vector3 = Vector3.ZERO, duration: float = 0.35) -> void`
* Допустимые ключи `left_anim` / `right_anim`: `"idle"`, `"telekinesis"`, `"summon"`, `"deformation"`, `"smash"`.
* Режимы `hand_mode`:
  * `"DEFAULT"` — возврат рук в стандартные оффсеты относительно `body`.
  * `"POINT_AT"` — правая (или ближняя) рука плавно выдвигается на 55% пути от `body` к `target_world_pos` (на высоте `Y + 1.2`) с анимацией `"telekinesis"` (или переданной).
  * `"LOOM_CLAWS"` — обе руки разводятся шире и выдвигаются вперёд над ареной с анимацией `"summon"` или `"deformation"`.
  * `"SLAM_POSE"` — замах обеих рук вверх с анимацией `"smash"`.

---

### 2.2. Якорная камера (`CBCameraDirector` — отдельный чистый хелпер или фасад в `CBMasterController`)

**Почему раньше камера смотрела в пустоту:** позиция фокуса вычислялась 1 раз в начале кат-сцены, пока Лич ещё стоял на фланге или был в полёте.

**Новое правило — Живой трекинг якоря каждый кадр:**
Камера хранит **активный режим якоря** и пересчитывает `desired_focus_pos` в `_process(delta)`:

| `target` | Как вычисляется `desired_focus_pos` каждый кадр |
| :--- | :--- |
| `"LICH"` | `lich_presence.get_face_anchor_world_pos()` (если Лич летит с фланга в центр — камера мягко ведёт его, а не смотрит в пустоту) |
| `"HERO"` | Актуальная 3D-позиция визуального узла героя |
| `"MIDPOINT"` | `hero_pos.lerp(lich_face_pos, 0.52)` — идеально для диалогов «лицом к лицу» перед Мостом |
| `"CELL"` | `arena_view.grid_to_world(target_cell)` |
| `"BOARD_CENTER"` | Геометрический центр активных клеток `state.grid` |

**Управляемые параметры кадра:**
* `director_camera_override: bool` — при `true` геймплейная камера не перезаписывает трансформ и `size`.
* `apply_director_shot(shot: Dictionary, anchor_resolver: Callable) -> void`:
  * `target`: строка из таблицы выше (по умолчанию `"MIDPOINT"`).
  * `cell`: `Vector2i` (используется при `target == "CELL"`).
  * `zoom_mul`: `float` в диапазоне `[0.55, 1.35]` (умножается на сохранённый `base_ortho_size`).
  * `angle_deg`: `Vector2(delta_yaw, delta_pitch)` поверх базовых углов камеры, зажатый в `yaw ∈ [-25.0, 25.0]`, `pitch ∈ [-15.0, 15.0]`.
  * `duration`: `float` — плавность перехода (твин переводит `_current_zoom_mul`, `_current_angle_offset` и вес бленда `_focus_pos` к `desired_focus_pos`; после окончания твина камера продолжает плавно следовать за живым якорем через `lerp` с коэффициентом `8.0 * delta`).
  * `shake`: `float` — одноразовый импульс затухающей тряски (складывается поверх позиции камеры, не сбивая якорь).
* `release_director_camera(duration: float = 0.35) -> void`:
  * Плавно возвращает `zoom_mul -> 1.0`, `angle_offset -> Vector2.ZERO`, затем снимает `director_camera_override = false`. При `duration <= 0.0` (Skip) — мгновенно.

---

### 2.3. Облачный текст у персонажей с Viewport Clamp (внутри `CBStageDirector`)

Оставляем **облачко около говорящего персонажа**, но делаем его физически неубиваемым:

1. **Проекция каждый кадр (`_update_bubble_screen_position()`):**
   * Определяет 3D-точку `anchor_3d`:
     * `speaker == "LICH"` → `lich_presence.get_speech_anchor_world_pos()`
     * `speaker == "HERO"` → `hero_world_pos + Vector3(0.0, 1.5, 0.0)`
     * `speaker == "CELL"` → `cell_world_pos + Vector3(0.0, 1.2, 0.0)`
   * Получает размер экрана `vp: Vector2 = get_viewport().get_visible_rect().size`.
   * Если `camera == null` или `camera.is_position_behind(anchor_3d)`:
     * `screen_anchor = Vector2(vp.x * 0.5, letterbox_height + 48.0)`
   * Иначе:
     * `screen_anchor = camera.unproject_position(anchor_3d)`
   * Вычисляет размер облачка `bsize: Vector2 = bubble_panel.size` (если `bsize == Vector2.ZERO`, брать `bubble_panel.get_combined_minimum_size()`).
   * Целевой левый верхний угол:
     * `raw_x = screen_anchor.x - bsize.x * 0.5`
     * `raw_y = screen_anchor.y - bsize.y - 20.0`
   * **Жёсткий Clamp внутри безопасной зоны (с учётом кино-шторок!):**
     * `top_safe = current_letterbox_px + 14.0`
     * `bottom_safe = vp.y - current_letterbox_px - bsize.y - 14.0`
     * `clamped_x = clampf(raw_x, 16.0, maxf(16.0, vp.x - bsize.x - 16.0))`
     * `clamped_y = clampf(raw_y, top_safe, maxf(top_safe, bottom_safe))`
     * `bubble_panel.position = Vector2(clamped_x, clamped_y)`
   * **Указатель (хвостик) облачка:** маленькая треугольная/квадратная метка снизу панели с локальным `x = clampf(screen_anchor.x - clamped_x, 18.0, bsize.x - 18.0)`. Даже если облачко прижало к краю экрана, игрок сразу видит, к кому оно относится.

2. **Печать, голос и челюсть:**
   * Текст хранится в `RichTextLabel` с `bbcode_enabled = true` (поддержка `[wave]`, `[shake]`, `[color=#...]`).
   * Побуквенный счётчик использует `visible_characters` (по очищенному от BBCode количеству символов `get_total_character_count()`), скорость `cps` по умолчанию `36.0` симв/сек.
   * При увеличении `visible_characters` на каждый 2-й не-пробельный символ:
     * Если `speaker == "LICH"`:
       * Вызвать `lich_voice.play_blip(resolved_tone)` (если `voice_tone` не задан, брать из эмоции: `idle/happy -> MOCKING`, `curious -> WHISPER`, `angry -> DRAMATIC`, `glitch -> ANNOYED`).
       * Вызвать `lich_presence.pulse_jaw(0.85)`.
   * Как только `visible_characters >= total_chars`: вызвать `lich_presence.close_jaw()`, показать маленький мигающий индикатор продолжения (`▼`) внутри угла облачка (если `wait_input == true`).

---

### 2.4. Единый формат такта (Beat Schema) и Конвейер `CBCutsceneDirector`

Создаётся новый чистый модуль **`scripts/presentation/cb_cutscene_director.gd`** (`class_name CBCutsceneDirector extends Node`), который оркестрирует `CBLichPresence3D`, фасад камеры, `CBStageDirector` (облачко + шторки + прожектор + глитч + вспышка) и колбэк логических команд доски.

**Схема словаря одного такта (`Dictionary`):**
```gdscript
{
	"lich": {
		"slot": "CENTER_NORTH",         # "CENTER_NORTH" | "CLOSE_FRONT" | "LEFT_FLANK" | "RIGHT_FLANK" | "HIDDEN_VOID"
		"keep_slot": false,             # true = не двигать из текущей позиции
		"allow_side_talk": false,       # false = если есть "say" от LICH, принудительно повернуть в "front"
		"emotion": "happy",             # "idle" | "happy" | "curious" | "angry" | "glitch"
		"left_hand": "idle",            # "idle" | "telekinesis" | "summon" | "deformation" | "smash"
		"right_hand": "telekinesis",
		"hand_mode": "POINT_AT",        # "DEFAULT" | "POINT_AT" | "LOOM_CLAWS" | "SLAM_POSE"
		"hand_target_cell": Vector2i(0, -3), # опционально для POINT_AT
		"duration": 0.45
	},
	"camera": {
		"target": "LICH",               # "LICH" | "HERO" | "MIDPOINT" | "CELL" | "BOARD_CENTER"
		"cell": Vector2i(0, 0),         # только если target == "CELL"
		"zoom_mul": 0.80,               # 0.55 .. 1.35
		"angle_deg": Vector2(0.0, 5.0), # (delta_yaw, delta_pitch)
		"duration": 0.45,
		"shake": 0.0
	},
	"fx": {
		"letterbox": true,              # bool — кино-шторки 0% <-> 9%
		"spotlight": "LICH",            # "NONE" | "LICH" | "HERO" | "CELL"
		"spotlight_cell": Vector2i(0, 0),
		"glitch": 0.0,                  # 0.0 .. 1.0 (экранный 2D глитч-оверлей)
		"flash": Color(0, 0, 0, 0),     # краткая вспышка экрана (если a > 0)
		"sfx": ""                       # имя SFX из CBSfxPlayer (опционально)
	},
	"board": {
		"cmd": "REVEAL_BRIDGE_PREVIEW", # логическая команда (ОБЯЗАТЕЛЬНО исполняется даже при Skip!)
		"params": {}
	},
	"say": {
		"speaker": "LICH",              # "LICH" | "HERO" | "CELL"
		"text": "Дальше — [wave]Замок[/wave].",
		"voice_tone": "",               # пусто = автоподбор по эмоции
		"cps": 36.0,
		"wait_input": true,             # true = ждёт Space/Enter/LMB; false = идёт по auto_delay
		"auto_delay": 0.8               # задержка после допечатывания (если wait_input == false)
	},
	"min_duration": 0.0                 # минимальная выдержка такта без текста (например, для пролёта камеры)
}
```

**Жёсткий жизненный цикл (Транзакция без утечек):**
1. **`play_cutscene(beats: Array[Dictionary], on_complete: Callable, options: Dictionary = {})`:**
   * Если уже идёт другая кат-сцена — корректно завершает её через `skip_cutscene()` (или сбрасывает токен).
   * `_run_token += 1`, `_active = true`, `_beats = beats`, `_beat_index = -1`, `_on_complete = on_complete`.
   * Захватывает **Stage Lock**:
     * Блокирует геймплейный ввод (`input_gateway.set_blocked(true)` или флаг в `CBMasterController`).
     * `lich_presence.director_override = true`.
     * `camera_director.director_camera_override = true`.
   * **Авто-защита от бага Моста:** проверяет первый такт (`beats[0]`): если `options.get("auto_center_lich", true)` и в `beats[0].get("lich", {})` не стоит `keep_slot: true`, автоматически добавляет в нулевой такт постановку `"slot": "CENTER_NORTH"` (если другой слот не указан явно).
   * Запускает `_advance_beat()`.
2. **Порядок внутри одного такта (`_run_beat(beat)`):**
   * **Шаг А (Логика доски):** если есть `"board"`, немедленно вызывается зарегистрированный `board_command_handler.call(cmd, params)` и ставится пометка, что индекс `_beat_index` исполнил `board`.
   * **Шаг Б (Актёр Лич):** если есть `"lich"` — применяются `stage_at`, `emotion`, `hands`. Дополнительно: если в такте есть `"say"` с `speaker == "LICH"` и не задано `allow_side_talk: true`, а Лич всё ещё имеет `side_name != "front"`, режиссёр принудительно вызывает `set_director_stage_slot("CENTER_NORTH", ...)` (гарантия 100%, что Лич никогда не говорит сбоку с выключенной челюстью).
   * **Шаг В (Камера и FX):** параллельно запускаются `camera_director.apply_director_shot(...)` и эффекты `CBStageDirector` (шторки, прожектор с живым 3D-трекингом якоря, глитч, вспышка, SFX).
   * **Шаг Г (Речь / Выдержка):**
     * Если есть `"say"` — запускается облачко.
       * При `Space` / `Enter` / `LMB`: если текст ещё печатается → мгновенно допечатать; если допечатан и `wait_input == true` → `_advance_beat()`.
       * Если `wait_input == false` → после допечатывания отсчитывается `auto_delay` через накопление `_beat_timer` в `_process(delta)` (никаких `create_timer`), затем `_advance_beat()`.
     * Если `"say"` нет → облачко скрывается, отсчитывается `maxf(min_duration, max_tween_duration)` через `_beat_timer`, затем `_advance_beat()`.
3. **`skip_cutscene()` (по удержанию `Esc` 0.45 сек или вызову из кода):**
   * Инкрементирует `_run_token += 1`.
   * Убивает все активные твины режиссёра, камеры и Лича.
   * **Докручивает логику:** проходит циклом `for i in range(_beat_index + 1, _beats.size())` и для каждого такта с ключом `"board"` вызывает `board_command_handler.call(cmd, params)`.
   * Применяет финальную эмоцию/слот последнего такта мгновенно (`duration = 0.0`).
   * Вызывает `_finish_cutscene(true)`.
4. **`_finish_cutscene(instant: bool)`:**
   * `_active = false`.
   * Скрывает облачко, закрывает челюсть (`lich_presence.close_jaw()`), выключает глитч-флаг Лича.
   * Плавно (или мгновенно при `instant == true`) убирает кино-шторки, прожектор и экранный глитч.
   * Вызывает `camera_director.release_director_camera(0.0 if instant else 0.35)`.
   * Снимает `lich_presence.director_override = false`.
   * Разблокирует ввод и вызывает `_on_complete.call()` (с обнулением `_on_complete = Callable()` до вызова, чтобы избежать повторного входа).

---

### 2.5. Библиотека сценариев (`scripts/presentation/cb_cutscene_library.gd`)
Чистый дата-модуль (`RefCounted`) со статическими функциями, возвращающими `Array[Dictionary]`:
* `build_bridge_intro(bridge_focus_cell: Vector2i)` — **исправленная сцена перед Мостом**:
  * Такт 1: Лич принудительно выходит в `CENTER_NORTH` (`"front"`), эмоция `"happy"`, камера берёт `target = "LICH"`, `zoom_mul = 0.78`, `letterbox = true`, облачко с репликой.
  * Такт 2: Лич `hand_mode = "POINT_AT"` на `bridge_focus_cell` (`"telekinesis"`), камера переезжает на `target = "CELL"` (мост), прожектор на мост, реплика про сдвиг/равновесие.
  * Такт 3: Возврат на `target = "MIDPOINT"`, `letterbox = false`, мягкий выход в геймплей Моста.
* `build_dungeon_drop_intro(arena_center_cell: Vector2i)` — перенос вступления перед Обвалом в Темницу на тот же формат.
* `build_boss_intro(arena_center_cell: Vector2i)` — перенос вступления к финальному Боссу на тот же формат (с эмоцией `"glitch"` и `"angry"`).

---

## 3. План делегирования Оркестратором на `/dsh-worker` (5 изолированных тикетов)

> **Инструкция для Neon:** Выполняй тикеты строго по порядку. Перед каждым тикетом скопируй нужные реальные сигнатуры из Шага 0 в `.agents/tmp_task.md`, добавь блок `ANTI-PITFALLS` из Раздела 1.2 и прогони `/dsh-worker`. После каждого тикета проверь `git diff --stat` и запусти оба headless-раннера Godot (`cb_verification_runner.gd` и `cb_boss_verification_runner.gd`).

### Тикет 1: Актёрский API на `CBLichPresence3D` (интеграция с `CBLichVisuals`)
* **Scope (изменять ТОЛЬКО):** `scripts/presentation/cb_lich_presence_3d.gd`
* **Конкретные требования воркеру:**
  1. Добавить `director_override: bool = false`. При `true` блокировать геймплейные перезаписи орбиты/эмоций (`sync_pose_from_state` и аналоги).
  2. Реализовать `get_face_anchor_world_pos() -> Vector3` (через `body.get_node_or_null("SpriteRig/HeadAnchor").global_position`) и `get_speech_anchor_world_pos() -> Vector3`.
  3. Реализовать `set_director_stage_slot(slot_name, anchor_world_center, duration)` для `CENTER_NORTH`, `CLOSE_FRONT`, `LEFT_FLANK`, `RIGHT_FLANK`, `HIDDEN_VOID` с принудительным `side_name = "front"` для фронтальных слотов.
  4. Реализовать `set_director_emotion(emotion_name)` с маппингом строго в 4 ключа `CBLichVisuals` (`idle`/`happy`/`curious`/`angry`) + процедурный режим `"glitch"` (мерцание голов + сдвиг `SpriteRig.position.x` + пульсация `u_white_glow_strength`, с полным сбросом при выходе).
  5. Реализовать `pulse_jaw(strength)` и `close_jaw()`, плавное затухание `_jaw_open` в `_process` и передачу в `CBLichVisuals.update_lich_rig(...)`.
  6. Реализовать `set_director_hands(left_anim, right_anim, hand_mode, target_world_pos, duration)` строго на ключах `CBLichVisuals._hand_anims`.
  7. Гарантировать чтение живого `cam_yaw_deg` от активной `Camera3D` при вызове `update_lich_rig(...)`.
* **Критерий приёмки:** Все тесты зелёные; 0 ошибок компиляции; существующее поведение вне кат-сцен не изменено.

### Тикет 2: Якорный фасад камеры (`CBCameraDirector`)
* **Scope (создать/изменять ТОЛЬКО):**
  * **Создать:** `scripts/presentation/cb_camera_director.gd` (`class_name CBCameraDirector extends Node`)
  * **Точечный хук:** `scripts/presentation/cb_master_controller.gd` (только проверка `if camera_director.is_active(): return` в геймплейном апдейте камеры + инициализация ссылки)
* **Конкретные требования воркеру:**
  1. Реализовать `bind(camera: Camera3D, base_size: float, base_rot_deg: Vector3)` и `set_anchor_resolver(resolver: Callable)`.
  2. Реализовать живой трекинг якорей (`"LICH"`, `"HERO"`, `"MIDPOINT"`, `"CELL"`, `"BOARD_CENTER"`) в `_process(delta)`, чтобы камера вела движущегося Лича, а не застывшую точку.
  3. Реализовать `apply_director_shot(shot: Dictionary)` (`zoom_mul` в `[0.55, 1.35]`, `angle_deg` в `[-25..25, -15..15]`, `duration`, `shake`) без смены `PROJECTION_ORTHOGONAL`.
  4. Реализовать `release_director_camera(duration: float)` с гарантированным возвратом к базе и снятием `director_camera_override`.
* **Критерий приёмки:** Вне кат-сцен камера работает идентично прошлой версии; 0 orphan-нод; оба раннера зелёные.

### Тикет 3: Облачный текст с Viewport Clamp и 2D-эффекты в `CBStageDirector`
* **Scope (изменять ТОЛЬКО):** `scripts/presentation/cb_stage_director.gd`
* **Конкретные требования воркеру:**
  1. Доработать/добавить облачко речи с привязкой к живой 3D-точке (`set_speech_anchor_provider(callable)`): каждый кадр `is_position_behind()` → `unproject_position()` → жёсткий `clamp` с учётом `current_letterbox_px` + динамическая позиция хвостика.
  2. Подключить побуквенную печать (`visible_characters`, BBCode-safe) с колбэком на каждый 2-й видимый символ для вызова `CBLichVoice` и `lich_presence.pulse_jaw()`, а также `finish_typing_immediately()` и сигнал `typing_finished`.
  3. Добавить/унифицировать управление 2D-эффектами для режиссёра: `set_letterbox(enabled, duration)`, `set_spotlight_provider(callable_or_empty)`, `set_screen_glitch(intensity: float)`, `trigger_flash(color: Color)`.
* **Критерий приёмки:** Облачко никогда не выходит за пределы вьюпорта (даже при 3D-точке за краем/сзади камеры); 0 ошибок в `--headless`.

### Тикет 4: Проигрыватель тактов `CBCutsceneDirector` + Библиотека сцен `cb_cutscene_library.gd`
* **Scope (создать ТОЛЬКО):**
  * `scripts/presentation/cb_cutscene_director.gd`
  * `scripts/presentation/cb_cutscene_library.gd`
* **Конкретные требования воркеру:**
  1. Реализовать `CBCutsceneDirector` строго по жизненному циклу Раздела 2.4 (`play_cutscene`, `_run_token`, авто-центрирование Лича в `CENTER_NORTH`, принудительный `"front"` при репликах `LICH`, обработка `Space`/`Enter`/`LMB` и удержания `Esc` 0.45s, транзакционный `skip_cutscene()` с докруткой всех оставшихся `"board"` команд, единый `_finish_cutscene()`).
  2. Не использовать `get_tree().create_timer()` — выдержки `auto_delay` и `min_duration` вести через `_beat_timer` в `_process(delta)`.
  3. Реализовать в `cb_cutscene_library.gd` сценарии `build_bridge_intro`, `build_dungeon_drop_intro`, `build_boss_intro` с сохранением/усилением актуальных реплик из текущей кодовой базы (оркестратор передаёт их из Шага 0).
* **Критерий приёмки:** Компилируется без предупреждений, 0 зависимостей в `scripts/core/`.

### Тикет 5: Подключение в `CBMasterController` + Headless-автотесты регрессии
* **Scope (изменять ТОЛЬКО):**
  * `scripts/presentation/cb_master_controller.gd`
  * `scripts/debug/cb_verification_runner.gd`
* **Конкретные требования воркеру:**
  1. Подключить `CBCameraDirector` и `CBCutsceneDirector` в `CBMasterController`, зарегистрировать `anchor_resolver` и `board_command_handler`.
  2. Перевести запуск кат-сцены перед Мостом (а также Обвала в Темницу и интро Босса) на `cutscene_director.play_cutscene(...)`, удалив старые разрозненные вызовы фокуса камеры и реплик, вызывавшие рассинхрон.
  3. Добавить в `cb_verification_runner.gd` **5 новых headless-тестов**:
     * **Тест 1 (Регрессия бага Моста):** Лич предварительно переведён на боковой слот `LEFT_FLANK` (`side_name = "left"`). Запускается `build_bridge_intro` → проверить, что `director_override == true`, `side_name` переключился в `"front"`, позиция Лича переведена в `CENTER_NORTH`, а `camera_director` отслеживает живой `get_face_anchor_world_pos()`.
     * **Тест 2 (Маппинг эмоций и глитч):** `set_director_emotion("smug")` → `"happy"`, `set_director_emotion("unknown")` → `"idle"`, `set_director_emotion("glitch")` включает `_glitch_active` и чисто сбрасывает `SpriteRig.position.x == 0.0` при возврате в `"idle"`.
     * **Тест 3 (Авто-челюсть):** `pulse_jaw(1.0)` поднимает `_jaw_open`, тик `_process` плавно снижает его к `0.0`, `close_jaw()` мгновенно обнуляет.
     * **Тест 4 (Viewport Clamp облачка):** подать 3D-точку далеко за краем экрана и позади камеры → позиция облачка строго внутри `[16, vp - size - 16]` с учётом `letterbox`.
     * **Тест 5 (Транзакционный Skip):** запустить кат-сцену из 3 тактов с `"board"`-командой на последнем такте, сразу вызвать `skip_cutscene()` → проверить, что `"board"`-команда исполнилась ровно 1 раз, `on_complete` вызван, а `director_override` снят на Личе и камере.
* **Критерий приёмки:** 100% PASSED в обоих раннерах (`cb_verification_runner.gd` и `cb_boss_verification_runner.gd`), 0 orphan-нод, 0 физических нод.