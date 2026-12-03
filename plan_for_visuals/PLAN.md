# PLAN.md — Трекер разработки

## Инструкция для агента
При запуске новой сессии найди первую незавершенную задачу (`[ ]`), выполни только её, обнови чекбокс в таблице и запиши краткий итог в лог.

## Задачи

### Этап 0: Изучение корневой дирректории проекта
- [x] Создать PLAN.md
- [x] Изучить корневую директорию проекта (билд v1.9.9) и `visuals_for_project`

### Этап 1: Подготовка и перенос базовых ресурсов визуала
- [x] Перенести ассеты (`assets/forest/*`, `assets/hero/*`), шейдеры (`shaders/*.gdshader`) и документацию (`docs/*`) в корневую структуру проекта, обновив пути с `res://contract_branch/...` на `res://...`

### Этап 2: Интеграция пост-процесса (`cb_pixelate_crt`)
- [x] Добавить `PixelPostProcess` (`CanvasLayer` `layer = 0` с `ColorRect` и `cb_pixelate_crt.gdshader`) в `contract_main.tscn` и проверить порядок слоёв относительно `MinimalHud`, `StageDirector`, `LichPresence`, `ContractTableUi` и `MainMenuUi`

### Этап 3: Интеграция визуала героя (`CBHeroVisuals`, `CBHeroScarf`, `cb_hero_fakelight`)
- [x] Перенести `cb_hero_visuals.gd` и `cb_hero_scarf.gd` в `scripts/presentation/`, адаптировав под актуальные пути и 4-стороннюю орбиту камеры (`CameraSide` / `Q`/`E`)
- [x] Подключить риг героя, анимации `idle`/`hit`, вспышку урона и шарф в `cb_mesh_factory.gd` и `cb_arena_view_3d.gd`

### Этап 4: Интеграция визуала лесного биома (`CBForestVisuals` и частицы)
- [x] Перенести `cb_forest_visuals.gd` в `scripts/presentation/`, адаптировав пути к ассетам и шейдерам
- [x] Подключить процедурные тайлы пола, декор (трава/галька), пропы (деревья/камни/новогоднее дерево), зимнюю палитру и частицы листвы/каменной крошки в `cb_mesh_factory.gd` и `cb_arena_view_3d.gd` с учётом `tile_visual_biome` (сценарные переходы v1.9.8+)

### Этап 5: Верификация и проверка в Godot
- [x] Прогнать автотесты (`cb_verification_runner.gd`, `cb_boss_verification_runner.gd`) и проверить запуск `contract_main.tscn` без ошибок рендера и с соблюдением архитектурных контрактов

### Этап 6: Фиксация вариаций пропов, 2.5D-анимации переноса и эффект телекинеза Лича
- [x] Зафиксировать вариацию лесных пропов (`_tree_prop_specs`) при `SWAP_BLOCKS`, `PUSH_TREE`, `TREE_FELL_ABYSS`, `ROW_SHIFTED`, `ARENA_COMPRESSED` и `ARENA_SPLIT`
- [x] Переработать анимации `_animate_swap_arc`, `_animate_tree_push_flight` и `_spawn_falling_tree_fx` под 2.5D-спрайты (убрать 3D-поворот по Y на 180° и наклон по X, добавить экранно-ориентированный наклон Z и squash-and-stretch)
- [x] Добавить эффект телекинеза Лича: подъём и фиолетовый outline в `cb_forest_prop_crossed.gdshader` + поднимающиеся фиолетовые частицы в `cb_forest_visuals.gd`, подключить к телеграфам и полёту пропов
- [x] Проверить через Godot 4.7.2 headless (`cb_verification_runner.gd`, `cb_boss_verification_runner.gd`, `contract_main.tscn`)

### Этап 7: Фикс дублирования падающего пропа и плавное затухание телекинеза
- [x] Убирать `TreeVisual` с осыпающегося/рвущегося тайла в `_extract_crumbled_and_fallen_visuals`, если проп уже перенесён или уничтожен на этом же ходу (`SWAP_EXECUTED`, `TREE_PUSHED`, `TREE_FELL_ABYSS`, `OBSTACLE_DESTROYED`)
- [x] Сделать плавное затухание обводки, спуска и частиц телекинеза (`0.28с`) после установки объекта на новую клетку
- [x] Проверить в Godot 4.7.2 headless (`cb_verification_runner.gd`, `cb_boss_verification_runner.gd`, `contract_main.tscn`)

### Этап 8: Визуальный перенос пропа в бездну при осыпании целевой клетки
- [x] Сохранять спек пропа в `_falling_tree_specs` и отмечать целевые клетки переноса (`_tree_moved_to_cells`) в `_propagate_tree_prop_specs`
- [x] В `_animate_swap_arc` и `_animate_tree_push_flight` при отсутствии `_tile_nodes.has(dst)` (целевая клетка осыпалась/удалена) проигрывать перенос пропа в бездну (`_spawn_moved_tree_abyss_fx`) вместо исчезновения
- [x] Проверить в Godot 4.7.2 headless (`cb_verification_runner.gd`, `cb_boss_verification_runner.gd`, `contract_main.tscn`)

## Лог разработки
- **Этап 0 (завершён):** Изучена структура нового билда `v1.9.9` в корневой директории (`scripts/core`, `scripts/presentation`, `scripts/debug`, `tools`, `data`, `audio`, `contract_main.tscn`, `Branch_Merged_Current_State.md`) и папка `visuals_for_project/real-project-test/contract_branch` (ассеты, 7 шейдеров, `CBForestVisuals`, `CBHeroVisuals`, `CBHeroScarf`, пост-процесс `cb_pixelate_crt`, спецификации в `docs/`). Составлен план интеграции визуальных доработок.
- **Этап 1 (завершён):** Перенесены `.png` ассеты (`assets/forest/`, `assets/hero/`), 7 шейдеров (`shaders/`) и 8 `.SPEC.md` документов (`docs/`) в корневую структуру проекта без устаревших `.import`/`.uid` файлов.
- **Этап 2 (завершён):** В `contract_main.tscn` добавлен слой `PixelPostProcess` (`layer = 0`) с `PixelateRect` и `cb_pixelate_crt.gdshader`; проверено, что все UI-слои (`MinimalHud=1`, `StageDirector=2`, `LichPresence=3`, `ContractTableUi=4`, `MainMenuUi=5`, `tear=6`, `F5=10`) находятся строго выше пост-процесса.
- **Этап 3 (завершён):** Перенесены `cb_hero_visuals.gd` и `cb_hero_scarf.gd` в `scripts/presentation/` с обновлением путей и поддержкой 4-стороннего поворота камеры (`camera_yaw_deg` / `_get_screen_move_dir`); риг героя, анимации `idle`/`hit`, вспышка урона и шарф подключены в `cb_mesh_factory.gd`, `cb_arena_view_3d.gd` и `cb_master_controller.gd`.
- **Этап 4 (завершён):** Перенесён `cb_forest_visuals.gd` в `scripts/presentation/` с обновлением путей; процедурные тайлы пола, декор, пропы (деревья/камни/новогоднее дерево), зимняя палитра и частицы интегрированы в `cb_mesh_factory.gd` и `cb_arena_view_3d.gd` с поддержкой `tile_visual_biome` и орбиты камеры.
- **Этап 5 (завершён):** Выполнена статическая проверка (`STALE_CONTRACT_BRANCH_HITS=0`, `CORE_NODE_HITS=0`, `MISSING_RES_PATHS=0`) и прогоны в Godot 4.7.2 headless: `cb_verification_runner.gd` (`100% PASSED`, exit=0), `cb_boss_verification_runner.gd` (`100% PASSED`, exit=0), `contract_main.tscn --quit-after 3` (exit=0) и `tools/cb_boss_studio.tscn --quit-after 3` (exit=0), без ошибок в логах.
- **Этап 6 (завершён):** Зафиксирована вариация лесных пропов в `cb_arena_view_3d.gd` (`_tree_prop_specs`, `_falling_tree_specs`, `_propagate_tree_prop_specs`) и `cb_mesh_factory.gd` (`prop_spec_override`); переработаны `_animate_swap_arc`, `_animate_tree_push_flight` и `_spawn_falling_tree_fx` под 2.5D-спрайты с учётом поворота камеры; добавлен эффект телекинеза (подъём + парение + фиолетовый outline в `cb_forest_prop_crossed.gdshader` и поднимающиеся частицы `LichLiftParticles` в `cb_forest_visuals.gd`) для телеграфов и полётов. Проверено в Godot 4.7.2 headless (`cb_verification_runner.gd` — `100% PASSED`, `cb_boss_verification_runner.gd` — `100% PASSED`, `contract_main.tscn --quit-after 3` — `exit=0`, без ошибок и предупреждений в логах).
- **Этап 7 (завершён):** В `cb_arena_view_3d.gd` добавлено отслеживание убранных с клетки пропов (`_moved_away_tree_cells`), чтобы осыпающийся/рвущийся тайл в `_extract_crumbled_and_fallen_visuals` терял `TreeVisual` и не дублировал падающий объект в бездну. Реализовано плавное затухание телекинеза (`0.28с` через `TRANS_CUBIC`/`EASE_OUT`): плавный спуск (`smoothstep`) и пиксельное затухание обводки в `cb_forest_prop_crossed.gdshader`, `set_prop_lich_hold_value` и `stop_lich_lift_particles` в `cb_forest_visuals.gd`, fade-out в `_end_lich_flight` и `_sync_lich_held_props` с защитой от гонок токеном. Проверено в Godot 4.7.2 headless (`cb_verification_runner.gd` — `100% PASSED`, `cb_boss_verification_runner.gd` — `100% PASSED`, `contract_main.tscn --quit-after 3` — `exit=0`, без ошибок и предупреждений в логах).
- **Этап 8 (завершён):** В `cb_arena_view_3d.gd` добавлено отслеживание целевых клеток переноса (`_tree_moved_to_cells`) и сохранение спеков в `_falling_tree_specs` при `TILES_CRUMBLED` и `ARENA_TORN`. Реализован метод `_spawn_moved_tree_abyss_fx()`, который при отсутствии целевого тайла в `_animate_swap_arc` и `_animate_tree_push_flight` переносит объект на место исчезнувшей клетки и плавно роняет его в бездну с освобождением ноды. Проверено в Godot 4.7.2 headless (`cb_verification_runner.gd` — `100% PASSED`, `cb_boss_verification_runner.gd` — `100% PASSED`, `contract_main.tscn --quit-after 3` — `exit=0`, без ошибок и предупреждений в логах).