# Текущее состояние и архитектура проекта (`res://contract_branch/`, v1.9.9)

> **Контекст:** Устаревший прототип `res://lich_board_25d/` заменён изолированной веткой **`res://contract_branch/`**, разработанной строго по Парадигме «Железного контракта» (спецификация [spec_contract_branch_v1.md](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/spec_contract_branch_v1.md) и дельта-спецификации [update_to_v1_7.md](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/update_to_v1_7.md), [update_to_v1_8.md](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/update_to_v1_8.md), [update_to_v1_9.md](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/update_to_v1_9.md), [update_to_v1_9_5.md](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/update_to_v1_9_5.md), [update_to_v1_9_6.md](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/update_to_v1_9_6.md), [update_to_v1_9_7.md](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/update_to_v1_9_7.md), [update_to_v1_9_8.md](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/update_to_v1_9_8.md), [update_to_v1_9_9.md](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/update_to_v1_9_9.md)). Настоящий документ фиксирует фактически реализованную архитектуру `v1.9.9`, точную карту файлов, историю обновлений `v1.9.1–v1.9.9` и статус верификации.

---

## 1. Обзор, изоляция и карта файлов

Вся реализация изолирована внутри `res://contract_branch/`:
- **`project.godot` не модифицирован**, `Autoload`-синглтоны и `InputMap` не используются.
- Единая сцена запуска: [contract_main.tscn](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/contract_main.tscn) (`71` строка, запуск по `F6`).
- Префикс всех классов: `CB`, строгая статическая типизация GDScript (Godot 4.7.2, `gl_compatibility`).
- **Нулевое использование физического движка** (`CharacterBody3D`, `RigidBody3D`, `StaticBody3D`, `Area3D` отсутствуют) и **0** вызовов `change_scene_to_file()`.
- Слой `scripts/core/` полностью отвязан от `Node`, `Node3D`, `Node2D`, `SceneTree`, `CanvasLayer` и `Control` (только `RefCounted` и `Resource`).

### Поток данных и управления

```mermaid
flowchart LR
    Input["CBInputGateway (ARENA/TABLE/CUTSCENE/MENU + Q/E)"] -->|"move / rotate / table / cutscene / menu"| Master["CBMasterController"]
    Master -->|"step_direction(rotated_dir)"| Seq["CBGameSequencer"]
    Seq -->|"CUTSCENE / SCRIPTED_SCENARIO"| Dir["CBStageDirector (layer=2, tear=6) + CBScriptedSequence"]
    Seq -->|"BOSS_SANCTUM"| Boss["CBBossChoreographer + CBBossArenaMorpher"]
    Studio["CBBossStudio (tools/cb_boss_studio.tscn)"] -->|"JSON Preset"| Enc["CBEncounterPreset + CBEncounterPlayer"]
    Enc --> Boss
    Seq -->|"resolve_move()"| Turn["CBTurnResolver (Фазы 1..5)"]
    Turn -->|"Фаза 3 / 4"| Mind["CBLichMind + CBLichCausality + CBLichAbilities"]
    Turn -->|"Мутации"| State["CBWorldState + CBForestBuilder"]
    Turn -->|"Array[TurnEvent]"| Master
    Master --> View["CBArenaView3D (3D-тайлы, волны, полёт, телеграфы)"]
    Master --> Lich["CBLichPresence3D (4 стороны, орбита 3D) + CBLichVoice"]
    Master --> Hud["CBMinimalHud (layer=1 + F5 layer=10) + CBMainMenuUi (layer=5)"]
    Master --> Sfx["CBSfxPlayer (18 WAV)"]
```

### Полный инвентарь файлов `res://contract_branch/`

| Слой | Файл | Строк | Ответственность |
| :--- | :--- | :---: | :--- |
| **Сцена** | [contract_main.tscn](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/contract_main.tscn) | 71 | Корневая сцена `CBMasterController` с дочерними узлами камеры, ввода, 3D-арены, Лича, `LichVoice`, звука, HUD, `OldTable3D`, `ContractTableUi`, `StageDirector` и `MainMenuUi` |
| **Сцена (Studio)** | [cb_boss_studio.tscn](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/tools/cb_boss_studio.tscn) | 55 | Изолированная сцена конструктора боёв `CBBossStudio` |
| **Core (Данные)** | [cb_types.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_types.gd) | 376 | Перечисления (`Stage`, `Biome`, `CameraSide`, `CameraMode`, `LichMove.CUSTOM_TEAR`), математика поворота (`camera_side_yaw_deg`, `rotate_input_dir`), `PendingLichMove`, `TurnEvent` |
| **Core (Данные)** | [cb_world_state.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_world_state.gd) | 245 | Разреженная сетка `grid`, враги, `primed_blasts`, `chasm_*`, `mind`, `rules`, `camera_side`, `camera_mode`, `boss_*` |
| **Core (Контракты)** | [cb_contract_def.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_contract_def.gd) | 39 | Иммутабельное описание одного контракта (`id`, `title`, `contract_class`, `tier`, `min_biome`, `mutex_group`, BBCode выгоды/цены, `ops`) |
| **Core (Контракты)** | [cb_contract_catalog.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_contract_catalog.gd) | 305 | Глоссарий STS-тултипов (`GLOSSARY`), Обет `vow_origin`, пул из `12` игровых контрактов и реактивный генератор 3 карт `draw_three_for_table` |
| **Core (Контракты)** | [cb_contract_ruleset.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_contract_ruleset.gd) | 202 | Декларативный реестр активных правил: `recompute()`, `sign_contract()`, `suspend_all_for_boss()`, `pop_newest_contract()`, `has_mutex_group()` |
| **Core (Конфиг)** | [cb_pacing_profile.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_pacing_profile.gd) | 66 | Профиль `ON_GAME` (включая `lich_mind_config`) и слот `ARCADE` |
| **Core (ИИ Лича)** | [cb_lich_mind_config.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_lich_mind_config.gd) | 59 | Ресурс настройки характера Лича (`default`, `schemer`, `relentless`: спейсинг КД, анти-стены, паузы) |
| **Core (ИИ Лича)** | [cb_lich_plan.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_lich_plan.gd) | 15 | Структура атомарной 2–3-шаговой связки в памяти Лича |
| **Core (Конфиг)** | [cb_biome_profile.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_biome_profile.gd) | 51 | Лестница биомов (`FOREST`, `CASTLE`, `DUNGEON`, `BOSS_SANCTUM`) и открытые в каждом акте способности Лича |
| **Core (Босс)** | [cb_boss_arena_morpher.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_boss_arena_morpher.gd) | 142 | Маски арены босса (`WALLED_9X9`, `SHRUNK_5X5`, `CROSS_4`, `CORRIDOR`, `OPEN_9X9`, `CUSTOM_RECT`) со смещением `center` и 1-компонентной связностью |
| **Core (Босс)** | [cb_boss_choreographer.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_boss_choreographer.gd) | 533 | 5-фазный «Сонет» в `BOSS_SANCTUM`, примитивы босса (`ARENA_MORPH` с `center`/`post_edits`, `CUSTOM_TEAR`, `HAND_SLAM`, `STONE_BARRAGE`, `SYMMETRY_SHIFT`), разрыв контрактов |
| **Core (Пресеты)** | [cb_encounter_preset.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_encounter_preset.gd) | 228 | JSON-схема пресета боя: фазы (`camera_side`, `camera_mode`, `CUSTOM_RECT`), таймлайн ходов `T0..Tn`, условия остановки |
| **Core (Пресеты)** | [cb_encounter_player.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_encounter_player.gd) | 548 | Рантайм и превью-проигрыватель пресетов (`start_phase()`, `step_turn()`, `build_preview_state()` с превью `ARENA_MORPH` на том же ходу) |
| **Core (Финал)** | [cb_ending_catalog.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_ending_catalog.gd) | 89 | Дата-таблица 3 слотов финального выбора (`"ENDING"`) и генератор эпилогов `build_epilogue_sequence()` |
| **Core (Постановка)** | [cb_scripted_sequence.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_scripted_sequence.gd) | 117 | Декларативный конструктор шагов катсцен (включая `step_camera_side`, `step_camera_mode`) и переходов биомов |
| **Core (Постановка)** | [cb_transition_scenario.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_transition_scenario.gd) | 152 | Карта сценарных переходов `find_for_transition()`, фабрика отладочного коридора `create_debug_scripted_corridor()` |
| **Core (Мир)** | [cb_forest_builder.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_forest_builder.gd) | 727 | Органическая сферическая маска окна, осыпание пустых краевых карманов, защита чэннелинг-клетки, BFS-связность |
| **Core (Обучение)** | [cb_tutorial_script.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_tutorial_script.gd) | 239 | 4-этюдное бессловесное обучение и `SKIP_PORTAL` |
| **Core (Цикл)** | [cb_game_sequencer.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_game_sequencer.gd) | 415 | Машина стадий (`MAIN_MENU`, `CONTRACT_TABLE`, `TUTORIAL`, `ON_GAME`, `INTERMISSION_FIELD`, `CUTSCENE`, `SCRIPTED_SCENARIO`, `BOSS_FIGHT`), тайминг 4 контрактов, переход в Чертог Лича, отладочные прыжки |
| **Core (ИИ Лича)** | [cb_lich_abilities.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_lich_abilities.gd) | 1713 | Параметризованные конструкторы способностей, живая ресинхронизация, гамбиты Актов 1–3 |
| **Core (ИИ Лича)** | [cb_lich_causality.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_lich_causality.gd) | 907 | Проверка 1-компонентной BFS-связности, `would_create_wall_cluster`, `is_strictly_trapped`, маршрутизатор `evaluate` |
| **Core (ИИ Лича)** | [cb_lich_mind.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_lich_mind.gd) | 1400 | Мозг Лича `v1.9.6`: `dot_score` + `observe_scale`, анти-стены `evaluate_board_clutter`, клапан врагов, `BAIT_SWAP_D1`, 3 атомарные связки и `F5` |
| **Core (Реплики)** | [cb_lich_taunts.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_lich_taunts.gd) | 124 | Короткие реплики (`2–6` слов) по `CauseId`, привычкам, связкам и спецтриггерам |
| **Core (Резолвер)** | [cb_turn_resolver.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/core/cb_turn_resolver.gd) | 2772 | Развязанный конвейер, единый слот чэннелинга (`countdown = 2`), спейсинг КД (`2/1/1` + выдох), `bark_cooldown_turns`, штраф `0-dodge`, босс-телеграфы |
| **Presentation** | [cb_palette.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/presentation/cb_palette.gd) | 58 | Палитра Zughy 32 (включая `FLOOR_BOSS_SANCTUM` и `BOSS_WARN_AMBER`) |
| **Presentation** | [cb_mesh_factory.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/presentation/cb_mesh_factory.gd) | 936 | Процедурная 2.5D-геометрия тайлов, препятствий, врагов, `BOSS_BEACON` и маркеров + пипы `add_countdown_pips()` |
| **Presentation** | [cb_input_gateway.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/presentation/cb_input_gateway.gd) | 187 | Буфер `buffer=1`, `Telegraph Input Guard`, `InputMode`, `Q`/`E`, `R`, `Tab`, `Enter`/`Space`, `Esc`, `F1`–`F5` (`Shift+F5`), `F7`–`F9` |
| **Presentation** | [cb_arena_view_3d.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/presentation/cb_arena_view_3d.gd) | 1134 | 2.5D-рендер, `anim_config`, полёт/дуга, золотые пипы на `pending_lich_move`, полные телеграфы `ARENA_MORPH` и `CUSTOM_TEAR` |
| **Presentation** | [cb_lich_presence_3d.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/presentation/cb_lich_presence_3d.gd) | 420 | Фигура Лича на противоположной стороне камеры (`4` стороны), локальный базис рук `_hand_world`, орбита 4 контрактов, речь *MiSide* (`layer = 3`) |
| **Presentation** | [cb_lich_voice.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/presentation/cb_lich_voice.gd) | 89 | Выделенный синтезатор голоса Лича (`AudioStreamPlayer`, `max_polyphony = 4`) с 4 тональностями `VoiceTone` |
| **Presentation** | [cb_main_menu_ui.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/presentation/cb_main_menu_ui.gd) | 172 | Главное меню (`layer = 5`) с кнопками `НАЧАТЬ`, `ОБУЧЕНИЕ`, слотами `АРКАДА`/`РИТМ` и `ВЫХОД` |
| **Presentation** | [cb_old_table_3d.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/presentation/cb_old_table_3d.gd) | 102 | Процедурная 3D-столешница Старого стола (0 физических/Area нод) с плавным выездом/уездом |
| **Presentation** | [cb_contract_table_ui.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/presentation/cb_contract_table_ui.gd) | 302 | Нативные 2D-карточки контрактов и финального выбора `"ENDING"` (`layer = 4`), STS-тултипы |
| **Presentation** | [cb_minimal_hud.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/presentation/cb_minimal_hud.gd) | 223 | Угловой HUD (`layer = 1`: `HP`, раунд/биом/фаза босса, печати контрактов), справка по `Tab` и оверлей мыслей `F5` (`layer = 10`) |
| **Presentation** | [cb_stage_director.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/presentation/cb_stage_director.gd) | 621 | Режиссёр катсцен (`layer = 2`), оверлей разрыва контракта `CBContractTearOverlay` (`layer = 6`), директивы `CAMERA_SIDE` и `CAMERA_MODE` |
| **Presentation** | [cb_sfx_player.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/presentation/cb_sfx_player.gd) | 179 | Проигрыватель `18` `.wav`-эффектов по событиям хода и поставщик потоков `get_stream()` |
| **Presentation** | [cb_master_controller.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/presentation/cb_master_controller.gd) | 843 | Связующий контроллер: 4-сторонняя орбита камеры, поворот управления `rotate_input_dir`, `CameraMode`, смещение на `BOSS_ARENA_MORPHED`, `Shift+F5` |
| **Tools** | [cb_boss_studio.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/tools/cb_boss_studio.gd) | 1707 | Редактор боёв с 4 слоями (`Ландшафт`, `Предметы`, `Атаки`, `Катсцена`), линией `A->B`, `CUSTOM_TEAR`, `ARENA_MORPH` в Ландшафте, поворотом/режимом камеры и `▶ Тест` |
| **Данные** | [sonnet_boss.json](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/data/encounters/sonnet_boss.json) / [custom_boss.json](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/data/encounters/custom_boss.json) | 557 / 177 | Эталонный JSON-пресет 5-фазного «Сонета» и рабочий пресет конструктора |
| **Debug** | [cb_verification_runner.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/debug/cb_verification_runner.gd) | 3181 | Основной headless-раннер (**52 автотеста**, без входа в босса) |
| **Debug (Boss)** | [cb_boss_verification_runner.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/debug/cb_boss_verification_runner.gd) | 455 | Изолированный headless-раннер босса и студии (**10 автотестов** для `BOSS_SANCTUM` и `CBBossStudio`) |
| **Аудио** | [AUDIO_MANIFEST.md](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/AUDIO_MANIFEST.md) + `audio/sfx/*.wav` | 80 | Спецификация, генератор [generate_sfx.py](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/audio/generate_sfx.py) (`441` строка) и `18` сгенерированных 8-битных `.wav` файлов |

### Графическая подсистема (изолированная зона художника)

Графическая интеграция ведётся художником обособленно; геймплейная и архитектурная разработка **не изменяет** следующие каталоги и визуальные модули:
- **`assets/`** (`assets/forest/`, `assets/hero/`) — атласы пола/декора леса и спрайтшиты героя (`idle`, `hit` по 4 направлениям).
- **`shaders/`** — шейдеры тайлов, пропсов, спрайта/фейк-света/шарфа героя, частиц и постпроцесса (`cb_forest_floor_tile.gdshader`, `cb_forest_prop_crossed.gdshader`, `cb_hero_fakelight.gdshader`, `cb_hero_sprite.gdshader`, `cb_ny_confetti_particle.gdshader`, `cb_pixelate_crt.gdshader`, `cb_scarf_ribbon.gdshader`).
- **`scripts/presentation/` (визуальные модули художника):** `cb_forest_visuals.gd`, `cb_hero_visuals.gd`, `cb_hero_scarf.gd`, а также визуальная подсистема Старого стола (`cb_table_theme.gd`, `cb_old_table_3d.gd`, `cb_flip_transition.gd`, `cb_contract_table_ui.gd` — дальнейшая полировка визуала и переворота стола передана художнику).
- **`docs/`** (`docs/forest/`, `docs/hero/`, `docs/postprocess/`) — технические спецификации визуальных модулей.
- **`plan_for_visuals/PLAN.md`** — личный план развития графики художника.

---

## 2. Жизненный цикл, стадии и прогрессия биомов

### Стадии (`CBTypes.Stage`)
1. `TUTORIAL` — стартовое бессловесное обучение из 4 этюдов (можно пропустить физическим выходом влево через `SKIP_WARNING -> SKIP_PORTAL`).
2. `ON_GAME` — основной игровой цикл на открытой безстенной арене. За раунд требуется собрать `beacons_per_round = 2` дальних Маяка (`FOREST_BEACON`), после чего открывается дальний `NEXT_ROUND_PORTAL`.
3. `INTERMISSION_FIELD` — спокойная комната `5×5` между раундами со `SPARRING_RUNE`, зарезервированными слотами `FUTURE_PEDESTAL_SLOT` и выходом в следующий раунд.

### Параметры `CBPacingProfile.create_on_game()`
- `beacons_per_round = 2` (`1` в `ARCADE`)
- `rounds_per_biome = 2` (`1` в `ARCADE`)
- `lich_action_cooldown = 2` (в рантайме сжимается до `mini(1, lich_action_cooldown)` после исполнения хода)
- `stall_pressure_turns = 6`
- `base_window_radius = 3` (`7×7`), `max_window_radius = 5` (`11×11`)
- `window_deadzone = 1`, `window_shift_step = 2`, `distant_goal_margin = 3` (`N + 3`)

### Лестница биомов (`CBTypes.Biome`)
- **Раунды 1–2 — `FOREST` («ЛЕС»):** деревья-преграды, `STALKER`, `SWAP_BLOCKS`, `PUSH_TREE`, `SUMMON_RARE_ENEMY`, гамбит `FOREST_WALL`.
- **Раунды 3–4 — `CASTLE` («ЗАМОК»):** каменные колонны, добавляются `CHARGER`, `SHIFT_ROW` (1–5 рядов, `UNIFORM`/`SHEAR`/`SPLIT`, `carry_actors=false` *Rug-Pull*), `PLACE_TRAP` (`SPIKE_TRAP`), `SPLIT_TEAR`, `CROSS_SPLIT`, `DOUBLE_SHIFT`, 5-рядная волна `EXPAND_5`.
- **Раунды 5+ — `DUNGEON` («ТЕМНИЦА»):** обсидиановые обелиски, добавляются `LEAPER` и `SENTINEL`, `TEAR_ARENA` (ширина `1..3` с 1–2 мостиками-ловушками), `COMPLEX_TRAP` (`BLAST_TRAP`), `COMPRESS_ARENA` (частичное/полное и `COMPRESS_AND_RESTORE`), `GUARD_ROOM`, `ABYSS_CASCADE`.

### Скользящее окно и дальние цели
- Контур арены в `ON_GAME` формируется органической сферической маской `CBForestBuilder.is_cell_in_organic_window()` со срезом оторванных зубцов.
- При выходе игрока за `window_deadzone = 1` от `window_center` окно сдвигается на `2` клетки (в Фазе 3.5 — **строго после** действия Лича): дальний хвост осыпается (`TILES_CRUMBLED`), фронт дорастает (`TILES_GROWN`) с 1-компонентным ремонтом связности.
- Маяки и Портал спавнятся в пустоте на расстоянии `N + 3`, отображаются в 3D (`DistantVoidGoal`) и врастают в сетку по мере приближения окна.

---

## 3. Ввод и бессловесное обучение

### `CBInputGateway`
- Управление: `WASD` / Стрелки (движение/удар), `R` (перезапуск текущего этапа), `F1` (добавить `BEACON`), `F2` (пропустить обучение), `F3` (прыжок в Замок), `F4` (прыжок в Темницу), `F5` (оверлей мыслей Лича).
- Жёсткий буфер на `1` следующую команду; при появлении нового опасного телеграфа (`new_dangerous_telegraph == true`) срабатывает `Telegraph Input Guard` (`0.14 сек`).
- **Чистый Move-Only:** `SPACE` (`WAIT`) отсутствует. Упор в `WALL`, пустоту или обычное `TREE` не тикает мир (ранний возврат в Фазе 1). Исключения: упор в целевое дерево активного `SWAP_BLOCKS` (сразу исполняет обмен) и аварийный 0-выходной софтлок.

### `CBTutorialScript` (4 этюда)
1. **Этюд 1:** шаг до `TUTORIAL_BEACON` в `(3, 0)` (слева доступен 2-шаговый `SKIP_PORTAL` через `SKIP_WARNING`).
2. **Этюд 2 (v1.6.3):** у `(3, -1)` Лич телеграфирует `SWAP_BLOCKS (3,-2) ↔ (4,-2)` (*«Мешает? Поменяю.»*). После освобождения `(3,-2)` и шага туда Лич сразу кастует закрывающий `SWAP_BLOCKS (4,-2) ↔ (3,-3)` (*«Верну дерево — не пройдёшь!»*). Шаг на фиолетовый круг `(3,-3)` срывает каст (`SWAP_BLOCKED`) и открывает Этюд 3; отступление возвращает дерево и запускает цикл переоткрытия до наступа на круг.
3. **Этюд 3:** в `(3, -4)` Лич толкает дерево с `(3, -7)` на юг (`PUSH_TREE`); шаг в сторону даёт `CLOSE_CALL` и открывает проход `(5, -5)`.
4. **Этюд 4:** в зале `3×3` Лич призывает врага в `(8, -5)`; сближение до `(7, -5)` вызывает красный телеграф атаки, уворот через `Lunge-on-Miss` и добивание за 2 удара без урона открывают `NEXT_ROUND_PORTAL` в `(9, -5)`.

---

## 4. Конвейер хода (`CBTurnResolver`, v1.6.1–v1.6.2)

Функция `CBTurnResolver.resolve_move(state, dir, pacing, tutorial)` исполняет ход строго в следующем порядке:

1. **Фаза 1 (Игрок):** валидация шага/атаки/упора; обработка `SUMMON_BLOCKED` и `TRAP_BLOCKED` при шаге на телеграф Лича; триггеры Маяков/Порталов/ловушек (`SPIKE_TRAP` бьёт `-1 HP`, `BLAST_TRAP` взводится с `fuse = 2`).
2. **Фаза 1.5 (Тектоника Лича):** если `pending_lich_move` — `SHIFT_ROW`, `COMPRESS_ARENA`, `SPLIT_TEAR` или тектонический `COMPOSITE_ACT`, он исполняется **до** врагов (перенося или срывая актёров, лишая смещённых врагов телеграфа на этот ход).
3. **Фаза 2 (Враги):** активация телеграфов (`STALKER`, `CHARGER`, `LEAPER`, `SENTINEL` с универсальным крушением препятствий `OBSTACLE_DESTROYED` при попадании в дерево/колонну/обелиск) либо шаг + постановка нового телеграфа.
4. **Фаза 2.5 (Взрывные руны):** тик `primed_blasts`; на `fuse == 0` детонация `+` креста (`BLAST_DETONATED`), `-1 HP` игроку и врагам, снос преград и цепная детонация соседних `BLAST_TRAP` (`fuse = 1`).
5. **Фаза 3 (Исполнение Лича):** оставшиеся способности (`SWAP_BLOCKS`, `PUSH_TREE`, `SUMMON_RARE_ENEMY`, `PLACE_TRAP`, `COMPLEX_TRAP`, `TEAR_ARENA`, нетектонический `COMPOSITE_ACT`). В `_execute_composite_act()` при потере полной безопасности выполняется частичное проигрывание безопасных под-ходов.
6. **Фаза 3.5 (Скользящее окно — v1.6.1):** `_apply_window_shift_if_needed()` и `_update_goal_progress()` вызываются **после** Лича и врагов, поэтому осыпание дальних блоков больше не срывает запланированный Личом ход.
7. **Фаза 4 (Наблюдение и план Лича):** `state.mind.observe_turn(state, events)`, затем выбор из `queued_lich_moves` (с живой ресинхронизацией) либо `CBLichCausality.evaluate(state, pacing)` → `LICH_TELEGRAPHED`.
8. **Фаза 5 (Смерть):** в `TUTORIAL` — сброс текущего этюда, в `INTERMISSION_FIELD` — восстановление HP, в `ON_GAME` — `PLAYER_DIED`.

---

## 5. Враги, ловушки и разломы арены

| Архетип | Биом | HP | Механика телеграфа и атаки |
| :--- | :--- | :---: | :--- |
| `STALKER` | Все | 2 | На `manhattan == 1` телеграфирует клетку игрока; при уклонении делает выпад на освободившуюся клетку (`Lunge-on-Miss`, `CLOSE_CALL`) |
| `CHARGER` | Замок+ | 2 | На прямой линии `d = 1..2` телеграфирует рывок на 2 клетки (`CHARGE`); пробивает дерево/колонну или срывается в край бездны |
| `LEAPER` | Темница | 2 | На `manhattan 1..2` (включая диагонали и ямы) телеграфирует прыжок (`LEAP`) через препятствия и разломы; давит обелиск при приземлении |
| `SENTINEL` | Темница | 2 | На `manhattan == 1` телеграфирует 4-сторонний `+` замах (`CLEAVE`), снося все преграды на соседних ортогоналях и делая выпад в 1 клетку |

- **`SPIKE_TRAP`:** максимум `2` на доске; срабатывает на `-1 HP` по игроку или врагу (разово), раздавливается толкаемой колонной (`PUSH_TREE`).
- **`BLAST_TRAP`:** максимум `2` на доске; взводится игроком (`fuse = 2`, честный выход за 2 шага) или врагом/деревом (`fuse = 1`), взрывает `+` крест `5` клеток с цепной реакцией.
- **`TEAR_ARENA` / `SPLIT_TEAR`:** ломаный разлом шириной `1..3` или раздвижение двух половин арены с `1–2` мостиками-ловушками; закрывается через `COMPRESS_ARENA` (частично по 1 шагу или полностью, с опцией `restore_window` для восстановления размера окна).

---

## 6. Интеллект и способности Лича (`CBLichAbilities`, `CBLichCausality`, `CBLichMind`)

- **Параметризованные конструкторы (`CBLichAbilities`):** все приёмы вызываются через `opts: Dictionary`; `build_shift` поддерживает `width=1..5`, `distance=1..3`, `pattern="UNIFORM"|"SHEAR"|"SPLIT"`, `carry_actors=true|false` (*Rug-Pull*).
- **Контрактная безопасность (`CBLichCausality`):** любой ход проверяется на сохранение 1-компонентной связности BFS (`is_move_connectivity_safe`). Для `COMPOSITE_ACT` с `PUSH_TREE` выполняется дополнительная проверка со снятым игроком на линии толчка (`ignore_player_on_push = true`), исключающая замуровывание соседних клеток.
- **Трёхслойный мозг (`CBLichMind`):**
  1. **Состояние и привычки:** `hp_ratio`, `stress`, `boredom`, `respect`, `boldness` (`0.25 -> 0.56+ -> 0.80+`), скользящее окно из `8` ходов игрока (`rush_score`, `combat_score`, `hesitation_score` → `player_intent`), персистентные привычки забега (`habit_trap_breaker`, `habit_edge_baiter`).
  2. **6D Embedding + 6 настроений (`Mood`):** вектор `[direct_threat, path_disrupt, board_reshape, combo_setup, spectacle, give_space]` и режимы `OBSERVE`, `PLAYFUL`, `HERD`, `AMBUSH`, `CATASTROPHE`, `MERCY_TEST`.
  3. **1-Ply Lookahead и анти-зацикливание:** оценка вероятности шагов игрока `P(cell)` с бонусами за `+intercept`, тактические вилки `+fork` (`1–2` безопасных выхода) и синергии; при тихом срыве хода включается 3-ходовый кулдаун `aborted_label` со штрафом `1.85` (`+aborted_cd`).
- **Фирменные гамбиты Актов 1–3:** `FOREST_WALL` (Акт 1), `SPLIT_TEAR` / `CROSS_SPLIT` / `DOUBLE_SHIFT` / `EXPAND_5` (Акт 2), `GUARD_ROOM` / `ABYSS_CASCADE` (Акт 3).

---

## 7. 2.5D-презентация, камера, семиотика и аудио

- **Камера «Вариант Б», 4 стороны света и `CameraMode` (`CBMasterController`):** `Camera3D.PROJECTION_ORTHOGONAL`, `pitch = -52°`, поворот орбиты на 4 стороны (`SOUTH 0°`, `EAST 90°`, `NORTH 180°`, `WEST -90°` по `Q`/`E` или директиве `CAMERA_SIDE`) с противоположным размещением Лича и поворотом `WASD` через `CBTypes.rotate_input_dir()`. Режимы камеры (`CBTypes.CameraMode`): `ARENA_CENTER` (центр арены с плавным переходом к новому центру при `BOSS_ARENA_MORPHED`) и `FOLLOW_HERO` (следование за героем с мёртвой зоной `±3.0 × ±2.5`).
- **Двухканальная семиотика (`CBArenaView3D` + `CBMeshFactory`):**
  - `DANGER` (красный + жёлтый акцент): атаки врагов, `PUSH_TREE`, `SHIFT_EDGE`, `TEAR`, `CUSTOM_TEAR`, `COMPRESS_CRUSH`, `BLAST_DANGER`, `BOSS_SLAM_DANGER`.
  - `LICH_MAGIC` (фиолетовый + золотой): `SWAP_BLOCKS`, `SUMMON_RARE_ENEMY`, `TRAP`, `BLAST_PLACE`, `SHIFT_SAFE`, `BLAST_WARN`.
  - Телеграф `ARENA_MORPH` отображает полный отпечаток будущей арены (`TEAR` на исчезающих клетках, `SWAP` на появляющихся/периметре и `BOSS_WARN_2` в центре морфа).
- **Диегетическая подача и отладка:** фигура `CBLichPresence3D` с репликами *MiSide*, угловой `CBMinimalHud`, оверлей чтения мыслей `F5` (`MindOverlayPanel`) и 18 `.wav` через `CBSfxPlayer`.

---

## 8. Журнал обновлений `v1.9.1 – v1.9.5` (Boss Studio, Постановка и «Думающий Лич»)

| Версия | Основные изменения |
| :--- | :--- |
| **v1.9.1** | Создан изолированный конструктор боёв [cb_boss_studio.tscn](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/tools/cb_boss_studio.tscn) + [cb_boss_studio.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/tools/cb_boss_studio.gd), формат пресетов `CBEncounterPreset` (JSON, включая `CUSTOM_RECT`) и проигрыватель `CBEncounterPlayer`; добавлены 4 слоя (`Ландшафт`, `Предметы`, `Атаки`, `Катсцена`), таймлайн ходов `T0..Tn`, рисование зажатием ЛКМ / стирание ПКМ и живой `▶ Тест`. |
| **v1.9.2** | Добавлена 4-сторонняя орбита камеры (`CameraSide`: `0°`/`90°`/`180°`/`-90°`), противоположное размещение Лича с локальным базисом рук (`_hand_world`), поворот управления героя `rotate_input_dir()`, клавиши `Q`/`E`, шаг катсцены `CAMERA_SIDE` и селектор стороны в студии. |
| **v1.9.3** | Добавлен линейный контроль `A -> B` для разрыва/сдвига/сжатия, поклеточный разрыв `CUSTOM_TEAR`, перенос `ARENA_MORPH` из вкладки `Атаки` во вкладку `Ландшафт` с выбором центра, `post_edits`, полным превью будущей арены на том же ходу `T` и расширенной панелью размеров арены. |
| **v1.9.4** | Добавлен `CBTypes.CameraMode` (`ARENA_CENTER` / `FOLLOW_HERO`), директива режиссёра `CAMERA_MODE`, селектор режима камеры в фазе и катсценах студии, а также плавное смещение камеры к центру новой арены при `BOSS_ARENA_MORPHED`. |
| **v1.9.5** | Эксперимент «Думающий Лич»: косинусный скоринг, `delayed_lich_moves`, фильтр `0-dodge`, `P1/P2`, 5 привычек, 6 Замыслов, `CBLichMindConfig` (`Shift+F5`). |
| **v1.9.6** | Откат-фикс «Чистый спейсинг, Анти-стены, Единый слот и Атомарные связки»: удалён `delayed_lich_moves` (возврат `<= 1` телеграфа с `countdown = 2` внутри `pending_lich_move` и защитой от осыпания), возвращён `dot_score` + `observe_scale = 2.0`, добавлены `base_cd` (`2/1/1` + выдох), клапан врагов, анти-стены (`evaluate_board_clutter` / `would_create_wall_cluster`), редкий `BAIT_SWAP_D1`, 3 тихие атомарные связки и `bark_cooldown_turns = 3`. |
| **v1.9.7** | «Живой Трикстер»: двухшлюзовый темп (`TempoState`: `QUIET`/`POISED`/`ACT`/`BURST`, шкала `attention`, 6 событийных триггеров, `BURST` с Леса 2 с обнулением внимания), фаза `POISED` (0 значков, `HandPose.POISED_HOVER`, шёпот) + Блеф (~60% внимания, `APPLAUSE_SHRUG`), 3-сторонняя орбита осмотра (`NORTH`/`WEST`/`EAST` без вращения камеры, 3 замка), 3 Трикстер-жеста (`<= 1`/раунд), память `dodge_side_streak`, удаление `RUG_PULL` из `ON_GAME` и строка `TEMPO` в `F5`. |
| **v1.9.8** | Первая мини-игра перехода «Мост к Замку» (`FOREST 2 -> CASTLE 1` в `Stage.SCRIPTED_SCENARIO`): 4-тактный сценарий (`_CastleBridgeScenario`), немой показ `SHIFT_ROW`, 2 волны врагов из-за ворот (`BRIDGE_GATE_SPAWN`), адаптивный `SHIFT_ROW`/`SHEAR` с гарантией `>= 2` общих клеток между рядами, поклеточный `tile_visual_biome`, 2-клеточные ворота `NEXT_ROUND_PORTAL`, быстрый `RESTART_SCENARIO` и хоткей `Shift+F8`. |
| **v1.9.9** | Вторая мини-игра перехода «Обвал в Темницу» (`CASTLE 2 -> DUNGEON 1` в `Stage.SCRIPTED_SCENARIO`): 3-фазный обвал зала `7×7` до `1×1` (`_DungeonCollapseScenario`), исполнение `CUSTOM_TEAR` в `CBTurnResolver`, нулевой урон HP (`SCENARIO_COLLAPSE_FALL`), две аутро-концовки (`COLLAPSE_EARLY` / `COLLAPSE_FULL` с `+0.20 respect` в `DUNGEON 1`), хоткей `Ctrl+F8` и фоллбэк тупикового кармана в Лесу. |
| **v1.10.0** | Реформа стола «Обратная сторона доски»: изолированный `SubViewport` (`own_world_3d = true`, вид сверху `-90°`) внутри `CBContractTableUi`, 3D-меш толстой плиты `CBFlipTransition` (`layer = 9`, `1.15 с`), ресурс художника `CBTableTheme`, кисть `LichHandRig2D`, «Взгляд вверх» (`-90° -> 0°` на `LichGazeRig3D` + `PokeButton` без выбора карт) и 3-тактное проявление `play_staged_reveal()` (Лич -> герой на клетке -> поле). Дальнейшая визуальная доработка передана художнику. |

---

## 9. Текущее тестовое покрытие и статус верификации

В основном раннере [cb_verification_runner.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/debug/cb_verification_runner.gd) реализовано и проходит **68 автоматических тестов** (не заходящих в босса):
- `30` базовых тестов ядра, обучения, замка, темницы, `CBLichMind` и 3 стресс-прогонов (`1000` Лес, `500` Замок, `500+` Темница);
- `7` тестов `v1.7.0` (развязка `step_player` + `step_world`, френдли-фаер, контракты, Старый стол);
- `5` тестов `v1.8.0` (`CBLichVoice`, `CBScriptedSequence`, `CBTransitionScenario`, `CBStageDirector`);
- `4` теста `v1.8.x / v1.9.0`: осыпание пустых краевых карманов без порчи деревьев, `SHIFT_ROW` leading-edge и `SHIFT_RUGPULL`, `anim_config` + полёт/дуга, `Stage.MAIN_MENU` и `18` `.wav`;
- `6` тестов `v1.9.6`: единый слот чэннелинга (`countdown = 2 -> 1`, срыв, без наложений), спейсинг и клапан врагов, анти-стены (`detour_excess` / `local_trees_5x5` / `cluster <= 2`), терраформирующий `SWAP` и редкий `BAIT_SWAP_D1`, 2-шаговые атомарные связки с тихим сбросом + `bark_cooldown`, защита `0-dodge` и стресс-тест;
- `6` тестов `v1.9.7`: непериодический темп и `BURST` с Леса 2 + обнуление внимания, `POISED` (0 значков) + Блеф (~60%), 3-сторонняя орбита без дёрганья и поворота камеры, 3 Трикстер-жеста + лимит `<= 1`/раунд, `dodge_side_streak` + маппинг контрактов, 500-ходовый стресс-прогон и синхронизация поз рук;
- `3` теста `v1.9.8`: немой показ и 4-тактные волны «Моста к Замку» (`BRIDGE_GATE_SPAWN`, `CHARGER`, отключение спавна у ворот), адаптивный `SHIFT_ROW`/`SHEAR` с сохранением BFS и завершение через ворота в `CASTLE 1`, `RESTART_SCENARIO` без повторной кат-сцены и `0` физики/`0` orphan-нод;
- `4` теста `v1.9.8/v1.9.9`: фикс тупикового кармана в Лесу (`_build_deadend_unclutter_fallback`), ранний срыв в «Обвале в Темницу» (`COLLAPSE_EARLY`, `0` урона HP), выживание до `1×1` (`COLLAPSE_FULL`, `+0.20 respect` в `DUNGEON 1`), единый слот телеграфа и `0` физики/`0` orphan-нод;
- `3` теста `v1.10.0`: переворот монеты `VOW`/`DRAFT` и скрытие 3D-Лича, fallback пустого `CBTableTheme` + синхронизация `LichHandRig2D`, «Взгляд вверх» + `5` кликов `PokeButton` (`+10 attention`, `0` физики/`0` orphan-нод).

В изолированном раннере босса [cb_boss_verification_runner.gd](file:///a:/Игры/Godot/Эксперименты/Эксперимент-2/dungeon/contract_branch/scripts/debug/cb_boss_verification_runner.gd) реализовано и проходит **10 автоматических тестов** для `BOSS_SANCTUM` и `CBBossStudio`:
- `6` тестов босс-локации `v1.9.0` (профиль, 5 масок `CBBossArenaMorpher`, `countdown`, 5-фазный «Сонет» и порядок разрыва 4 контрактов, чекпоинты Фаз 3–4, сцена с 3D-орбитой/разрывом/концовкой);
- `4` теста `v1.9.1–v1.9.4`: JSON-пресеты + `CBEncounterPlayer` + сцена `cb_boss_studio.tscn` (`0` физики, `0` orphan-узлов), 4-сторонний поворот камеры/Лича/управления, `CUSTOM_TEAR` + линейный `A->B` + `ARENA_MORPH` в Ландшафте, `CameraMode` + центрирование при морфе.

Последний прогон в **Godot 4.7.2 headless** (`--import --quit`, `cb_verification_runner.gd`, `cb_boss_verification_runner.gd`, `contract_main.tscn --quit-after 3`, `cb_boss_studio.tscn --quit-after 3`): **`100% PASSED`**, все коды возврата `0`, `stderr` пуст, `CORE_NODE_HITS=0`, `project.godot` не изменён.

---

## 10. Планы дальнейшего развития

1. **Этап v2.0 — Режим `ARCADE` (`table_every_round = true`), предметы/инвентарь и баланс:**
   - Активация кнопки `АРКАДА` в `CBMainMenuUi`, тонкая балансировка кривых `stress` / `boredom` / `boldness`.
2. **Этап v2.1 — Ритм-режим и музыкальное оформление:**
   - Активация кнопки `РИТМ` в `CBMainMenuUi`, фоновая/динамическая музыка.
