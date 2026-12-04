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

### Этап 9: Полупрозрачность объектов у героя, godrays маяков и стрелка-указатель
- [x] Добавить экранно-ориентированную полупрозрачность (Bayer 4×4 dithering, сильнее к верху спрайта) для объектов в радиусе 1 клетки на строке героя или ниже (`cb_forest_prop_crossed.gdshader`, `cb_forest_visuals.gd`, `cb_arena_view_3d.gd`)
- [x] Создать 3D-шейдер `shaders/cb_beacon_godrays.gdshader` (по референсу `plan_for_visuals/library/2D-shaders/godrays_sunbeams_2D`, не изменяя библиотеку) и подключить лучи цвета маяка/портала в `cb_mesh_factory.gd` и `cb_arena_view_3d.gd`
- [x] Добавить стрелку-указатель к активному маяку/порталу в `cb_minimal_hud.gd` (появляется, когда цель вне экрана) и передать камеру из `cb_master_controller.gd`
- [x] Проверить в Godot 4.7.2 headless (`cb_verification_runner.gd`, `cb_boss_verification_runner.gd`, `contract_main.tscn`)

### Этап 10: 2.5D-спрайты Лича (голова, челюсть, торс, руки, 13-цветный LUT)
- [x] Создать шейдер `shaders/cb_lich_sprite.gdshader` с 13-цветным LUT, мягким свечением/обводкой по белой маске (`#FFFFFF`) и мигающими звёздочками по чёрной маске (`#060606`) в 2 последних цветах LUT
- [x] Создать модуль `scripts/presentation/cb_lich_visuals.gd` для загрузки кадров `assets/lich/` (`torso`, `head`, `jawbone`, `hand`), генерации 13×1 LUT и сборки 2.5D-рига Лича
- [x] Подключить риг Лича в `cb_mesh_factory.gd` (`create_lich_visual`) и интегрировать эмоции (`Mood`), анимацию челюсти при речи, смену кадров торса/рук и боковые ракурсы (`NORTH`/`WEST`/`EAST` + орбита камеры) в `cb_lich_presence_3d.gd`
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
- **Этап 9 (завершён):** Добавлена экранно-ориентированная полупрозрачность (Bayer 4×4 dithering, сильнее к верху спрайта) для объектов в радиусе 1 клетки на строке героя или ниже (`cb_forest_prop_crossed.gdshader`, `cb_forest_visuals.gd`, `cb_arena_view_3d.gd`). Создан 3D-шейдер `shaders/cb_beacon_godrays.gdshader` (по референсу `godrays_sunbeams_2D`, библиотека `plan_for_visuals/library/` не изменена) и подключён к маякам и порталам в `cb_mesh_factory.gd` и `cb_arena_view_3d.gd`. В `cb_minimal_hud.gd` добавлена экранная стрелка-указатель к активному маяку/порталу за пределами экрана (`cb_master_controller.gd` передаёт камеру). Проверено в Godot 4.7.2 headless (`cb_verification_runner.gd` — `100% PASSED`, `cb_boss_verification_runner.gd` — `100% PASSED`, `contract_main.tscn --quit-after 3` — `exit=0`, без ошибок и предупреждений в логах).

- **Этап 9.1 (доработка):** Сужена зона полупрозрачности в `cb_arena_view_3d.gd` (`s_d.y == 1`, только строго ниже строки героя); godrays увеличены по высоте до `8.5` м в `cb_mesh_factory.gd` и сделаны более монолитными и вертикальными в `cb_beacon_godrays.gdshader`. Проверено в Godot 4.7.2 headless (`cb_boss_verification_runner.gd` — `100% PASSED`, `contract_main.tscn --quit-after 3` — `exit=0`, `0` ошибок в логах).

- **Этап 9.2 (доработка):** В `cb_beacon_godrays.gdshader` добавлен наклон луча (`u_beam_tilt = 1.25`, `u_slant = -0.12`) и плавное затухание у основания маяка (`smoothstep(0.98, 0.78, v_uv.y)`), чтобы столб света не перекрывал сам маяк. Проверено в Godot 4.7.2 headless (`contract_main.tscn --quit-after 3` — `exit=0`, `0` ошибок в логах).

- **Этап 10 (завершён):** 3D-плейсхолдер Лича заменён на систему 2.5D-спрайтов из `assets/lich/`: создан шейдер `shaders/cb_lich_sprite.gdshader` (13-цветный LUT, мягкая фиолетовая обводка/свечение по белой маске и мигающие звёздочки по чёрной маске в 2 последних цветах LUT `#98FF36`/`#FFF632`), модуль `scripts/presentation/cb_lich_visuals.gd`, подключение в `cb_mesh_factory.gd` и `cb_lich_presence_3d.gd` (эмоции по `CBLichMind.Mood`, анимация челюсти при речи/шёпоте, смена кадров торса и зеркальных рук, боковые ракурсы и компенсация поворота камеры). Проверено в Godot 4.7.2 headless (`cb_verification_runner.gd` — `100% PASSED`, `cb_boss_verification_runner.gd` — `100% PASSED`, `contract_main.tscn --quit-after 3` — `exit=0`, `0` ошибок в логах).
- **Этап 10.1 (завершён):** Увеличен масштаб спрайтов Лича (`PIXEL_SIZE = 0.068` в `cb_lich_visuals.gd`, пропорциональное смещение челюсти), Лич опущен ниже за игровой ареной (`LICH_BASE_Y = 0.15` в `cb_lich_presence_3d.gd`, расширены смещения рук `HAND_REST_L`/`HAND_REST_R` и скорректирован якорь облачка речи) чтобы целиком помещаться в экран, а также поменяны местами левая и правая боковые вариации (`rel_yaw >= 45` → `"left"`, `rel_yaw <= -45` → `"right"`).
- **Этап 10.2 (завершён):** Добавлен задний слой мантии головы `mantle_back_1.png` (`MantleBackSprite` → `JawSprite` → `HeadSprite` в `cb_lich_visuals.gd`), размер рук уменьшен на 25% (`HAND_SCALE = 0.75`), а перемещение Лича между сторонами арены в `cb_lich_presence_3d.gd` переведено на круговую/эллиптическую орбиту вокруг центра арены (`_orbit_angle`, через северную дугу при переходе Запад↔Восток), чтобы он не срезал маршрут сквозь тайлы.
- **Этап 10.3 (завершён):** Добавлена пасхалка с рождественской шапкой (`assets/secrets/santa_head.png`): при ударе героя по новогодней ёлке (`_shake_tree` + `CBForestVisuals.is_winter_active()`) шапка появляется на голове героя (`cb_hero_visuals.gd`) и на голове Лича (`cb_lich_visuals.gd`), сбрасывается при перезапуске (`cascade_in`).
- **Этап 10.4 (завершён):** Подключены новые наборы анимаций рук Лича (`idle_lefttside_1..7`, `idle_rightside_1..7`, `telekinesis_1..7`, `summon_1..6`, `deformation_1..5`, `smash_1..5`) в `cb_lich_visuals.gd`, `cb_lich_presence_3d.gd` и `cb_master_controller.gd` с зеркалированием боковых `idle` под ракурс (левый/правый) и зеркалированием активных анимаций при положении Лича справа (`flip_x = (side_name == "right")`).
- **Этап 10.5 (завершён):** Влиты изменения основной ветки `v1.10.0` (`CBFlipTransition`, `play_staged_reveal`, обновлённый стол контрактов) в `cb_master_controller.gd` и `cb_arena_view_3d.gd` с сохранением всех визуальных доработок и фиксов лямбд.
- **Этап 11 (завершён):** Подключён 9-slice UI контрактов (`assets/ui/contract.png` 32×32) в `cb_contract_table_ui.gd` через `NinePatchRect` и новый `canvas_item` LUT-шейдер `shaders/cb_contract_card.gdshader` с тремя палитрами по порядку (чёрная, красная, фиолетовая).
- **Этап 11.2 (завершён):** Карточки контрактов в `cb_contract_table_ui.gd` переведены на нативный `StyleBoxTexture` с 3× nearest-neighbor LUT-вариантами, а `shaders/cb_contract_card.gdshader` превращён в шейдер пиксельной надорванности краёв и уголков с уникальным `u_seed` на каждую карточку.
- **Этап 11.3 (завершён):** Обновлён 3D-стол в `cb_old_table_3d.gd`: основа стола тайлится из `assets/ui/wooden_desk.png` (32×32, LUT `#171C1F..#52303C`), а ковёр — из `assets/ui/carpet.png` (64×32: основная 32×32 часть + 32×32 бахрома по левому/правому краю, LUT `#100F24..#45283C`).
- **Этап 11.4 (завершён):** Плейсхолдер руки Лича на столе контрактов (`LichHandRig2D` в `cb_contract_table_ui.gd`) заменён на спрайт `assets/ui/lich_hand.png` (32×96) с 2D-шейдером `shaders/cb_lich_hand_2d.gdshader` (фиолетовое свечение и 1px обводка по белой маске).
- **Этап 11.5 (завершён):** Влиты изменения основной ветки в `cb_contract_table_ui.gd` (`sacrifice_preview_changed`, `_current_max_hp`, `locked_sacrifice` и ценники `0/-1/-2 ♥`) с сохранением 9-slice карточек, шейдера надорванности и `lich_hand.png`.