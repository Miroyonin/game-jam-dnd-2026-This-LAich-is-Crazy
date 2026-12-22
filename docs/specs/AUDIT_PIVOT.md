# AUDIT_PIVOT — Read-Only аудит и базовый снимок перед переходом на «Резонансную доску»

> **Статус:** Этап 0 (`STOP GATE`) выполнен. Код проекта **не изменён**. Создан только этот документ.
> **Управляющий контекст:** Переход от джем-парадигмы «Железного контракта» (`old`, отслужила своё на джеме) к парадигме «Резонансной доски» ([Парадигма Резонансной Доски.md](file:///a:/Игры/Godot/game-jam-dnd-2027/Парадигма%20Резонансной%20Доски.md)). Перед началом переделки владелец планирует сначала вычистить найденные дефекты/расхождения и спокойно зафиксировать дальнейшее направление.
> **Среда проверки:** Godot **`4.8.stable.steam.6b1d9928d`** (`A:\Games\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe`).

---

## 1. Исполнительное резюме

1. **Фундамент силён:** все 34 скрипта в `scripts/core/` (16 014 строк) на **100% свободны** от `Node`, `SceneTree`, `Tween`, `Timer`, `Input`, `SaveManager`, `AudioManager`, `DisplayServer` и физического движка. `SaveManager` уже реализует атомарную запись (`tmp` → `bak` → `rename`) и раздельные файлы `meta_memory.json` / `run_save.json` / `settings.json`.
2. **Документация существенно разошлась с кодом:** старые спеки (`old_specifications/*`), `README.md`, `AUDIO_MANIFEST.md` и даже часть допущений в `Спецификация к переработке.md` отражают более раннее состояние.
3. **Базовый прогон тестов сейчас КРАСНЫЙ (11 падений + 32 утёкших ObjectDB-экземпляра):**
   - `cb_verification_runner.gd`: **Exit = 1** (`26.26 s`), **8 FAIL**, **32 leaked ObjectDB instances** (`delta=32` в тесте моста).
   - `cb_boss_verification_runner.gd`: **Exit = 1** (`3.03 s`), **3 FAIL**.
   - Большинство падений — последствия незадокументированных правок последнего дня (`data/lich_dialogues.json`, добавление `cb_boot_loader.gd`, обход `plan_for_visuals/` сканером статики), но утечка **32 orphan-нод** в сцене моста и перекрытие `death_cause_*` правилами `death_generic_*` — реальные баги.
4. **Версия движка расходится с метаданными:** локальный бинарник — Godot **4.8.stable**, тогда как `project.godot` и `README.md` указывают `4.7`, а `old_specifications/Branch_Merged_Current_State.md` — `4.7.2`.

---

## 2. Статус Git и базовый прогон тестов

### 2.1. Git
* **Ветка:** `main` (трекает `origin/main`).
* **Последний коммит:** `9163e1d Коммит перед переделкой игры`.
* **Теги:** отсутствуют (тег на победной версии джема ещё не поставлен).
* **Незакоммиченные изменения рабочего дерева (`git status --short`):**
  * `D old_specifications/core_bundle.txt`
  * `D old_specifications/presentation_bundle.txt`
  * `D spec_contract_branch_v1.md`
  * `?? iron_contract_paradigm_v2.md`
  * `?? old_specifications/spec_contract_branch_v1.md`

### 2.2. Счётчик тестов (фактический)
* `scripts/debug/cb_verification_runner.gd` — **102** тестовые функции (`_test_*` / `test_*`), **5 414** строк.
* `scripts/debug/cb_boss_verification_runner.gd` — **31** тестовая функция, **1 565** строк.
* **Итого:** **133** тестовые функции (в `old_specifications` указано `68+10`, в `Спецификация к переработке.md` — `75+`).

### 2.3. Команды headless-запуска (PowerShell, с перехватом GUI-подсистемы Windows)
```powershell
$godot = "A:\Games\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
Start-Process -FilePath $godot -ArgumentList @("--headless","--path",".","-s","res://scripts/debug/cb_verification_runner.gd","--log-file","verify.log") -Wait -PassThru -NoNewWindow
Start-Process -FilePath $godot -ArgumentList @("--headless","--path",".","-s","res://scripts/debug/cb_boss_verification_runner.gd","--log-file","boss.log") -Wait -PassThru -NoNewWindow
```

### 2.4. Точный реестр всех 11 падений baseline

| Раннер | Место | Сообщение | Первопричина (подтверждена) | Тип |
| :--- | :--- | :--- | :--- | :--- |
| Main | `_test_static_isolation_and_anti_bloat` (`:262`) | `Forbidden token 'change_scene_to_file' found in res://plan_for_visuals/interface/PauseMenu.gd` | `_collect_gd_files("res://")` обходит папки с `.gdignore` (`plan_for_visuals/`) | Баг раннера |
| Main | `_test_static_isolation_and_anti_bloat` (`:262`) | `Forbidden token 'change_scene_to_file' found in res://plan_for_visuals/interface/StartupLoadingScreen.gd` | То же — архивная папка с `.gdignore` | Баг раннера |
| Main | `_test_static_isolation_and_anti_bloat` (`:262`) | `Forbidden token 'change_scene_to_file' found in res://scripts/presentation/cb_boot_loader.gd` | Новый экран загрузки (`boot_loader.tscn`) вызывает `change_scene_to_file` / `change_scene_to_packed` | Конфликт спеки и загрузчика |
| Main | `:707` | `Lich must NOT speak a reaction on enemy falling` | Новое поведение/реакция Лича нарушает старую проверку тишины при падении врага (нужна ревизия причины в `cb_master_controller.gd` / `lich_dialogues.json`) | Регрессия или устаревший тест |
| Main | `:3693` | `Bridge scene must leave 0 orphan nodes (delta=32)` + `WARNING: 32 ObjectDB instances were leaked at exit` | Реальная утечка 32 объектов/нод при очистке сцены моста к замку | **Реальный баг (утечка памяти)** |
| Main | `:5283` | `once_per_run dialogue must fire the first time in a run` | Тест ищет правило `table_intro_pokes`, **отсутствующее** в `data/lich_dialogues.json` | Устаревший тест |
| Main | `:5285` | `once_per_run dialogue must be skipped on repeat within the same run` | Тест ищет правило `table_intro_default`, **отсутствующее** в `data/lich_dialogues.json` | Устаревший тест |
| Main | `:5291` | `DEATH_RESPAWN must select the deaths_total_gte rule` | Тест ищет правило `death_three_plus`, **отсутствующее** в `data/lich_dialogues.json` | Устаревший тест |
| Boss | `:1504` | `2nd death with ENEMY must match death_cause_enemy` | Четыре правила `death_generic_*` имеют **`priority: 72`** (без `once`/`once_per_run`, `deaths_total_gte: 2`) и **полностью перекрывают** все 6 правил `death_cause_*` (`priority: 70`) | **Реальный баг в `data/lich_dialogues.json`** |
| Boss | `:1508` | `3rd death with already seen ENEMY cause must be silent` | То же перекрытие `death_generic_*` (`priority: 72`) — диалог никогда не молчит на смертях 3–4 | **Реальный баг в `data/lich_dialogues.json`** |
| Boss | `:1512` | `4th death with already seen ENEMY cause must be silent` | То же перекрытие `death_generic_*` | **Реальный баг в `data/lich_dialogues.json`** |

---

## 3. Актуальное дерево файлов и точные размеры

### 3.1. Корневые файлы (доки, сцены, конфиг)
| Строк | Файл | Примечание |
| :---: | :--- | :--- |
| 42 | `project.godot` | `main_scene = res://boot_loader.tscn`, Autoload: `SaveManager`, `AudioManager`, `features = ["4.7", "Forward Plus"]`, `renderer = gl_compatibility` |
| 31 | `boot_loader.tscn` | Стартовая сцена с анимацией и фоновой загрузкой `contract_main.tscn` |
| 114 | `contract_main.tscn` | Основная 2.5D-сцена (`CBMasterController`) |
| 27 | `default_bus_layout.tres` | 4 шины: `Master`, `Music`, `SFX`, `Voice` (шины `Ambience` нет) |
| 74 | `export_presets.cfg` | Пресеты экспорта |
| 46 | `README.md` | Устарели: ссылка на скриншот, запуск с `contract_main.tscn` вместо `boot_loader.tscn`, версия Godot `4.7` |
| 80 | `AUDIO_MANIFEST.md` | Устарел: описывает 14–18 `.wav` и отсутствие шин |
| 128 | `Парадигма Резонансной Доски.md` | **Новая управляющая философия** (заменяет «Железный контракт») |
| 182 | `Спецификация к переработке.md` | Ориентировочный план трансформации (Этапы 0–5), требует актуализации путей и списка багов |
| 218 | `Технический паттерн.md` | Инженерный стандарт (Tier 0–2, слои, аудиословарь, Godot 4 ловушки) |
| 166 | `iron_contract_paradigm_v2.md` | Архив (джем-парадигма) — **не применяется** к новой кампании |
| 454 | `спецификация.md` | Дельта-ТЗ к реформе диалогов/реакций Лича (предшественник текущего `lich_dialogues.json`) |

*(Файлы `ARCHITECTURE.md`, `ARTIST_MENU_AND_AUDIO_GUIDE.md`, `docs/design/*.md` в репозитории отсутствуют.)*

### 3.2. `scripts/core/` — **34 файла** (0 `Node`, 0 физики, 0 Autoload)
| Строк | Файл | Роль |
| :---: | :--- | :--- |
| 2 706 | `cb_turn_resolver.gd` | **Монолит #1:** конвейер хода, фазы 1–5, тектоника, сдвиг окна, босс-телеграфы |
| 2 119 | `cb_lich_mind.gd` | **Монолит #2:** адаптивный ИИ Лича, `TempoState`, орбита, 6D-скоринг, анти-стены, связки |
| 1 797 | `cb_lich_abilities.gd` | Конструкторы способностей и гамбитов Лича |
| 1 044 | `cb_forest_builder.gd` | Органическая маска скользящего окна, осыпание хвоста, BFS-связность |
| 896 | `cb_lich_causality.gd` | Проверка связности BFS, детектор кластеров стен и ловушек |
| 827 | `cb_boss_playlist_player.gd` | Проигрыватель плейлиста босса |
| 655 | `cb_game_sequencer.gd` | Автомат стадий (`MAIN_MENU`, `TUTORIAL`, `ON_GAME`, `INTERMISSION_FIELD`, `CONTRACT_TABLE`, `CUTSCENE`, `SCRIPTED_SCENARIO`, `BOSS_FIGHT`) |
| 651 | `cb_transition_scenario.gd` | Мини-игры переходов («Мост к Замку», «Обвал в Темницу») |
| 626 | `cb_jam_hazards.gd` | Джем-подтемы: `Рикошет` (молния) и `Инкубатор` (кокон) |
| 595 | `cb_encounter_player.gd` | Рантайм/превью проигрыватель JSON-пресетов боёв |
| 569 | `cb_tutorial_script.gd` | Пошаговое обучение |
| 481 | `cb_contract_effects.gd` | Эффекты контрактов |
| 457 | `cb_lich_narrative_engine.gd` | Декларативный движок диалогов поверх `data/lich_dialogues.json` (hot reload) |
| 391 | `cb_types.gd` | Все enum и чистые структуры (`Stage`, `Biome`, `TileType`, `LichMove`, `EventType`, `TurnEvent`, ...) |
| 379 | `cb_boss_arena_morpher.gd` | Морфинг масок арены босса |
| 376 | `cb_boss_adaptive_injector.gd` | Адаптивная инъекция угроз босса |
| 369 | `cb_meta_memory.gd` | Мета-память между забегами (привычки, смерти, ачивки, `santa_hat_found`) |
| 364 | `cb_contract_ruleset.gd` | Плоский реестр ~50 модификаторов от 21 контракта |
| 314 | `cb_boss_choreographer.gd` | Хореография 5-фазного босса «Сонет» |
| 301 | `cb_boss_playlist.gd` | Модель плейлиста босса |
| 283 | `cb_contract_catalog.gd` | Глоссарий, Обет, загрузчик `contracts.json` (комментарий устарел: пишет `17-card`) |
| 282 | `cb_world_state.gd` | Плоское глобальное состояние мира + окна + босса + джем-опасностей + стола |
| 245 | `cb_encounter_preset.gd` | JSON-схема пресетов боёв |
| 167 | `cb_achievement_catalog.gd` | 10 ачивок (включая `winter_miracle`) |
| 147 | `cb_scripted_sequence.gd` | Конструктор шагов катсцен |
| 112 | `cb_lich_taunts.gd` | Старые короткие реплики-заглушки по `CauseId` |
| 108 | `cb_ending_catalog.gd` | 3 концовки (прошиты темой «лИИча» и «хтонических багов») |
| 101 | `cb_lich_mind_config.gd` | Конфигурация характера ИИ Лича |
| 95 | `cb_lich_balance.gd` | Загрузчик `data/lich_balance.json` |
| 92 | `cb_contract_def.gd` | Модель одного контракта |
| 80 | `cb_pacing_profile.gd` | Профили `ON_GAME` и `ARCADE` (`create_arcade_slot()`) |
| 50 | `cb_biome_profile.gd` | Лестница биомов |
| 23 | `cb_locale.gd` | Переключатель локали RU/EN |
| 15 | `cb_lich_plan.gd` | Структура 2–3-шаговой связки ИИ |

### 3.3. `scripts/presentation/` — **27 файлов**
| Строк | Файл | Роль / Примечания |
| :---: | :--- | :--- |
| 2 775 | `cb_contract_table_ui.gd` | **Монолит UI #1:** содержит живой `SubViewport`, роспись пером, сгорание и **8 прямых вызовов `.wav` в обход `CBSfxPlayer`** |
| 2 228 | `cb_master_controller.gd` | **Монолит #2:** оркестрация ввода, камеры, музыки, `SaveManager`, `AudioManager`, речи |
| 2 187 | `cb_arena_view_3d.gd` | **Монолит #3:** 2.5D-арена, анимации полёта/падения, телеграфы, пасхалка шапки |
| 1 724 | `cb_main_menu_ui.gd` | **Монолит UI #4:** меню, настройки, 12 ссылок на `SaveManager`/`AudioManager`/`res://audio/` |
| 1 325 | `cb_stage_director.gd` | Катсцены и оверлей разрыва контракта |
| 1 091 | `cb_lich_presence_3d.gd` | 3D-присутствие Лича на орбите, поза рук, речь *MiSide* |
| 931 | `cb_minimal_hud.gd` | HUD, стрелка к маяку, оверлей мыслей `F5` |
| 914 | `cb_mesh_factory.gd` | Процедурные меши и сборка визуалов тайлов/врагов/пропов |
| 838 | `cb_castle_visuals.gd` | Визуалы Замка + **интегрирует `dungeon_props.png`**; ссылается на кириллический `сastle_decor.png`; содержит неиспользуемую константу `dungeon decor.png` |
| 779 | `cb_forest_visuals.gd` | Визуалы Леса, зима, телекинез |
| 454 | `cb_old_table_3d.gd` | 3D-стол + спрайтовый Лич за столом |
| 437 | `cb_pause_menu_ui.gd` | Меню паузы |
| 406 | `cb_cutscene_director.gd` | Режиссёр катсцен |
| 377 | `cb_lich_visuals.gd` | 2.5D-спрайты Лича (голова, челюсть, торс, руки, LUT, шапка) |
| 346 | `cb_main_menu_intro.gd` | Интерактивное интро меню (`audio/cutscene 1/`) |
| 344 | `cb_hero_visuals.gd` | Спрайты героя + шапка Санты |
| 233 | `cb_cutscene_library.gd` | Библиотека катсцен |
| 223 | `cb_sfx_player.gd` | Пул из 6 `AudioStreamPlayer`, 24 `REQUIRED_FILES` |
| 219 | `cb_flip_transition.gd` | **Облегчённая 2D fade/flash шторка** (`CanvasLayer` layer=9), уже НЕ 3D-плита |
| 205 | `cb_input_gateway.gd` | Ввод с буфером и `Telegraph Input Guard` |
| 193 | `cb_hero_scarf.gd` | Процедурный шарф героя |
| 171 | `cb_camera_director.gd` | Управление камерой |
| 106 | `cb_ui_fonts.gd` | Переключение Pixelify / OpenSans |
| 90 | `cb_lich_voice.gd` | Синтезатор голосовых блипов Лича |
| 72 | `cb_table_theme.gd` | `Null-Safe` контракт темы стола для художника |
| 62 | `cb_boot_loader.gd` | Стартовый загрузчик (`change_scene_to_packed` / `change_scene_to_file`) |
| 57 | `cb_palette.gd` | Палитра Zughy 32 |

### 3.4. `scripts/services/`, `scripts/debug/`, `tools/`, `data/`, `docs/`
* `scripts/services/`: `cb_audio_manager.gd` (140 строк), `cb_save_manager.gd` (396 строк).
* `scripts/debug/`: `cb_verification_runner.gd` (5 414 строк), `cb_boss_verification_runner.gd` (1 565 строк).
* `tools/`: `cb_boss_studio.gd` (1 936 строк) + `cb_boss_studio.tscn` (55 строк).
* `data/`: `contracts/contracts.json` (441 строка, **21 контракт**), `lich_dialogues.json` (2 017 строк), `lich_balance.json` (39 строк), `boss_patterns/` (**24 JSON**), `encounters/` (**3 JSON**).
* `docs/`: 8 визуальных `.SPEC.md` (`forest/`, `hero/`, `postprocess/`) + данный файл `docs/specs/AUDIT_PIVOT.md`.
* `shaders/`: **24** `.gdshader` файла.
* Папки с `.gdignore`: `.agents/`, `plan_for_visuals/`, `visuals_for_project/`.

---

## 4. Граф связей ключевых подсистем

| Класс | Число файлов-ссылок | Где используется |
| :--- | :---: | :--- |
| `CBWorldState` | **32** | Почти везде в `core/`, `presentation/`, `debug/`, `tools/` и `SaveManager` — главный общий контракт |
| `CBLichMind` | **12** | `cb_turn_resolver`, `cb_world_state`, `cb_lich_mind_config`, `cb_lich_narrative_engine`, `cb_meta_memory`, `cb_contract_table_ui`, `cb_flip_transition`, `cb_lich_visuals`, `cb_old_table_3d`, оба раннера |
| `CBJamHazards` | **11** | `cb_turn_resolver`, `cb_lich_abilities`, `cb_forest_builder`, `cb_boss_choreographer`, `cb_boss_arena_morpher`, `cb_boss_adaptive_injector`, `cb_encounter_player`, `cb_arena_view_3d`, оба раннера *(вынос в карантин затронет 11 файлов!)* |
| `CBTurnResolver` | **7** | `cb_game_sequencer`, `cb_transition_scenario`, `cb_boss_choreographer`, `cb_encounter_player`, оба раннера |
| `CBLichNarrativeEngine` | **5** | `cb_master_controller`, `cb_minimal_hud`, оба раннера |
| `CBGameSequencer` | **4** | `cb_master_controller`, оба раннера |
| `CBTableTheme` | **4** | `cb_contract_table_ui`, `cb_old_table_3d`, `cb_verification_runner` |

---

## 5. Аудит мёртвых, архивных и джем-следов

### 5.1. НЕ существуют в текущем коде (упомянуты в `Спецификация к переработке.md` по устаревшей памяти)
* `LICH.OS` — **0 вхождений**.
* `OVERWORLD_MAP` — **0 вхождений**.
* `BLAST_TRAP` — **0 вхождений**.
* `[ПАТЧ ПРИНЯТ]` / бинарные вставки `01001` — **0 вхождений**.
* Старый 3D-переворот плиты в `CBFlipTransition` — уже заменён на 2D fade/flash шторку.

### 5.2. Реально присутствующие следы и кандидаты на ревизию / карантин
* **`CBJamHazards` (Рикошет + Инкубатор):** 626 строк + связи в **11 файлах** + поля `active_ricochet`, `incubators` в `CBWorldState` + 7 полей в `CBContractRuleset` + события/SFX (`sfx_lightning_*`).
* **`CBPacingProfile.create_arcade_slot()`:** остаток режима `ARCADE` (не используется в основном цикле, упоминается в тестах/комментариях).
* **Словарь `data/lich_dialogues.json` и `cb_ending_catalog.gd`:** содержат джем-лор «лИИч», «цифровой данж», «хтонические баги», плюс 4 правила `death_generic_*`, перекрывающих `death_cause_*`.
* **Новогодняя пасхалка (`santa_hat_found` / `winter_miracle`):** размазана по 6 файлам (`cb_meta_memory.gd`, `cb_achievement_catalog.gd`, `cb_lich_narrative_engine.gd`, `cb_hero_visuals.gd`, `cb_lich_visuals.gd`, `cb_arena_view_3d.gd`).
* **`SubViewport` в `cb_contract_table_ui.gd`:** не мёртвый эксперимент, а **живой рендер стола** (строки 182–347, 751, 1009), закреплённый автотестом (`cb_verification_runner.gd:3895`).
* **Проблемы именования ассетов:**
  * `assets/castle/сastle_decor.png` — **кириллическая буква `с`** в имени файла и в `cb_castle_visuals.gd:22`.
  * `assets/dungeon/dungeon decor.png` — пробел в имени, константа `DUNGEON_DECOR_TEX_PATH` объявлена в `cb_castle_visuals.gd:24`, но не загружается.

---

## 6. Карта аудиослоя и шин

### 6.1. Шины и `AudioManager`
* `default_bus_layout.tres`: `Master` → `Music`, `SFX`, `Voice` (**шины `Ambience` нет**).
* `scripts/services/cb_audio_manager.gd`: жёстко зашиты оффсеты громкости:
  * `Master: 0.0 dB`
  * `Music: +6.0 dB`
  * `SFX: -12.0 dB`
  * `Voice: 0.0 dB`
* `SaveManager` хранит громкости тех же 4 шин в `settings.json`.

### 6.2. Файлы и обходы единого аудиороутера
* **Фактический состав `audio/`:**
  * `audio/sfx/` — **32 `.wav`** + `amb_menu_typing.mp3` (24 в `CBSfxPlayer.REQUIRED_FILES`).
  * `audio/sfx/keys/` — **20 `.wav`** клавиш (грузятся напрямую в `cb_main_menu_ui.gd:581`).
  * `audio/music/` — **5 `.wav`** (`main_menu`, `Forest`, `castle`, `dungeon`, `Boss_Lich`).
  * `audio/cutscene 1/` — **8 `.wav`** + `Таймкоды.txt` (грузятся напрямую в `cb_main_menu_intro.gd:134`).
* **Все точки прямой загрузки `res://audio/` (в обход `audio_dictionary.json`):**
  * `cb_sfx_player.gd:6` — `EVENT_SPECS` (основной пул 6 голосов, шина `SFX`).
  * `cb_contract_table_ui.gd:2736` — напрямую грузит **8 остальных `.wav`** (`sfx_blood_seal`, `sfx_card_hover`, `sfx_card_pick`, `sfx_contract_burn`, `sfx_lich_poke`, `sfx_lich_snap`, `sfx_look_up`, `sfx_quill_write`).
  * `cb_main_menu_ui.gd:563,570,581,622` — `mouse_click_on/off`, `keys/key_%02d.wav`, `main_menu.wav`.
  * `cb_main_menu_intro.gd:134` — `audio/cutscene 1/`.
  * `cb_master_controller.gd:836-842` — переключение музыки биомов через `AudioManager.play_music()`.

---

## 7. Безопасный план сохранения тестов при переходе на `pivot/resonant-board`

1. **Не переписывать джем-тесты вслепую и не удалять их.** Сначала починить/расклассифицировать 11 текущих падений на `main`, чтобы получить **честный зелёный baseline `133/133` + `0 orphan nodes`** до создания тега `jam-winner-v1` (или зафиксировать текущий коммит как `jam-winner-v1-raw`, а фикс — как `jam-winner-v1-green`).
2. **В `_test_static_isolation_and_anti_bloat()`:**
   * научить `_collect_gd_files()` уважать `.gdignore` (пропускать `plan_for_visuals/`, `visuals_for_project/`, `.agents/`);
   * явно занести `cb_boot_loader.gd` в список единственного допустимого исключения (или отказаться от `boot_loader.tscn` при желании держать строгую 1-сценовую архитектуру).
3. **Разделить тесты на 2 контура при переходе к кампании:**
   * `legacy_jam` — текущие проверки `ON_GAME` / `TUTORIAL` / `BRIDGE` / `COLLAPSE` / `BOSS_SANCTUM` (запускаются на нетронутом legacy-контуре);
   * `campaign` — новые тесты `CampaignState`, `traces` (с `reverted`), `PresenceController`, курсора (BFS), `manpu` и `audio_dictionary.json`.
4. **Не начинать с тяжёлого рефакторинга 2 706 + 2 119 строк «в лоб»**, пока не подтверждены ощущения *ма*, комической отлучки и экзаптации курсора в маленьком «Переходном срезе». Безопаснее оставить `CBTurnResolver` / `CBLichMind` целыми как legacy/тактический модуль и строить чистое компактное ядро кампании рядом.

---

## 8. Открытые вопросы и решения до старта Этапа 1

1. **Старт и гигиена багов:** чиним ли прямо на `main` (перед тегом `jam-winner-v1`) найденные дефекты — утечку **32 orphan-нод** в сцене моста, конфликт `death_generic_*` vs `death_cause_*`, пропуск `.gdignore` в тест-раннере, устаревшие ID в тестах, кириллицу в `сastle_decor.png` — или тегируем `main` как есть (`jam-winner-v1`) и чиним уже в рабочей ветке?
2. **Судьба `boot_loader.tscn`:** оставляем как единственный легальный `change_scene_to_packed` (и добавляем исключение в `_test_static_isolation_and_anti_bloat()`) или убираем, сделав `contract_main.tscn` главной сценой?
3. **Судьба `SubViewport` в `cb_contract_table_ui.gd`:** оставляем нетронутым в зоне художника (замороженный legacy-стол) или планируем замену?
4. **Архитектурный курс переработки:** идём через полную декомпозицию `cb_turn_resolver.gd` + `cb_lich_mind.gd` или держим джем-резолвер как изолированный тактический модуль и строим компактное ядро «Резонансной доски» рядом?
5. **Версия Godot:** фиксируем ли официально Godot **`4.8.stable`** (обновив `project.godot` и `README.md`)?
6. **Аудиошина `Ambience`:** добавляем 5-ю шину `Ambience` для `PERSONAL_MA` (воды/ветра/тишины) и уводим оффсеты `+6 / -12 dB` из кода `AudioManager` в `audio_dictionary.json`?
7. **Ввод курсора в кампании:** поддерживаем только мышь (математический пересечение с `Plane(Vector3.UP, 0)`, 0 физики) или сразу закладываем дублирование с клавиатуры (`WASD` + клавиша захвата блока)?
8. **Личный творческий вектор («Резонансная доска»):** какие 1–2 чувства или сцены для вас сейчас являются главным ядром новой игры (чтобы не подгонять решения под старые джем-привычки и не строить преждевременные абстракции)?
