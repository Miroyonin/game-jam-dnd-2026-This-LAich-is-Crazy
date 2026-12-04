# Update_to_v1.12.0: «Рикошет» (Молния смерти) и «Инкубатор» + 4 Контракта

> **Режим исполнения:** Строгая оркестрация через `/dsh-worker` (`opencode run` / `deepseek-v4.1-flash`).
> **База:** `res://contract_branch/` поверх `v1.11.0` (экономика `Max HP` и 17 контрактов).
> **Цель оркестратора (Neon):** Максимально делегировать код воркеру по 5 изолированным тикетам, самостоятельно выполняя только декомпозицию, ревью `git diff` и запуск обоих headless-раннеров Godot (`cb_verification_runner.gd` и `cb_boss_verification_runner.gd`).

## 0. Правила оркестрации и инварианты

1. **Строгий No-Edit для оркестратора:** Все правки `.gd` и `.md` файлов идут через `/dsh-worker` (исключение — только если воркер провалил один тикет 2 раза подряд).
2. **Изоляция от монолитов:** Вся новая механика выносится в чистый модуль `scripts/core/cb_jam_hazards.gd` (`CBJamHazards`, `RefCounted`). В `cb_turn_resolver.gd`, `cb_lich_mind.gd`, `cb_lich_abilities.gd` и `cb_forest_builder.gd` вставляются только короткие вызовы-хуки (по 2–6 строк).
3. **Неприкосновенные инварианты Godot 4:**
   * `scripts/core/` — строго `RefCounted`/`Resource` (без `Node`, `SceneTree`, `Control`, `Autoload`).
   * Ноль физических нод (`Area2D/3D`, `CollisionShape`, `CharacterBody`).
   * **Рикошет не пишется в `state.grid`** (хранится отдельно в `state.active_ricochet`, чтобы не ломать BFS-связность и скользящее окно).
   * Сохраняется 100% прохождение всех старых тестов + новые тесты из Тикета 5.

## 1. Механика 1: «Рикошет» (Молния смерти)

* **Когда открывается в базе:** Доступна Личу в `ON_GAME` сразу после 1-го Старого стола (**Лес 2+** / `round_index >= 2`).
* **Лимит на доске:** Максимум **1 активная молния** (`state.active_ricochet: Dictionary` или `null`).
* **Поля объекта `active_ricochet`:**
  * `pos: Vector2i` — текущая позиция опоры.
  * `next_target: Vector2i` — заранее вычисленная цель следующего прыжка (рисуется дугой-телеграфом).
  * `has_next_target: bool` — есть ли валидная цель на следующий ход.
  * `ttl: int` — оставшееся число прыжков (базово `6`, с учётом `state.rules.ricochet_ttl_delta`, минимум `2`).
  * `is_off_board: bool` — `true`, если `pos` выпала за пределы `state.grid` при сдвиге окна.

### Цикл работы Рикошета
1. **Призыв (`SPAWN_RICOCHET`, Фаза 3):** Лич использует штатный слот `pending_lich_move`. Молния появляется на ближайшей к герою опоре (дерево/колонна/враг/инкубатор) на дистанции `2..4` и **сразу вычисляет `next_target`**, подсвечивая дугу на следующий ход.
2. **Эвристика выбора `next_target`:**
   * Проверяется `is_off_board = not state.grid.has(bolt.pos)`.
   * Радиус поиска по Чебышёву: `R = 4` если `is_off_board`, иначе `R = 2`.
   * Ищутся все валидные опоры в радиусе `R` (исключая `bolt.pos`): **Игрок**, **живые враги (`hp > 0`)**, **Инкубаторы**, **преграды (`TREE` / `PILLAR`)**.
   * Выбирается опора с минимальным манхэттенским расстоянием до `state.player_pos` (тай-брейк: Игрок → Враг → Инкубатор → Преграда → детерминированно по координатам).
   * Если опор в радиусе `R` нет — `has_next_target = false` (молния гаснет на следующем тике).
3. **Исполнение прыжка (Фаза 2.5):**
   * Молния бьёт строго в ранее подсвеченный `next_target` (если герой ушёл с этой клетки в Фазе 1 — он честно увернулся!).
   * **Попадание по врагу на `next_target`:** враг получает `-(1 + state.rules.ricochet_enemy_damage_bonus)` HP (событие `RICOCHET_HIT_ENEMY`). Убитые враги обрабатываются через отложенную очистку и хуки смерти (`on_enemy_killed`).
   * **Попадание по Инкубатору на `next_target`:** Инкубатор **мгновенно раскалывается** (`INCUBATOR_CRUSHED`, срабатывает осколочный эффект, если взят контракт «Разрывная кладка»).
   * **Попадание по герою на `next_target`:**
     * Если `state.rules.ricochet_grounded_player == false` (база): герой получает **`-1 HP`** (`PLAYER_DAMAGED("ricochet")`), а молния **заземляется и исчезает** (`state.active_ricochet = null`).
     * Если `state.rules.ricochet_grounded_player == true` (контракт «Заземление»): герой **не получает урона**, молния не исчезает, а остаётся активной и на следующем шаге отскакивает дальше в ближайшую цель.
   * **Списание `ttl`:** если `not (bolt.is_off_board and state.rules.ricochet_persist_offboard)`, то `bolt.ttl -= 1`. Если `bolt.ttl <= 0`, молния исчезает (`RICOCHET_FADED`); иначе сразу пересчитывается новый `next_target`.

## 2. Механика 2: «Инкубатор» (Кокон обратного отсчёта)

* **Когда открывается в базе:** Доступен Личу с начала Замка (**Замок 1+** / `biome >= CASTLE`).
* **Хранение:** Массив `state.incubators: Array[Dictionary]` (не смешивается с `state.enemies`). Поля: `id: int`, `pos: Vector2i`, `countdown: int` (базово `3`).
* **Лимит на доске:** Максимум **2 активных Инкубатора** одновременно.

### Цикл работы Инкубатора
1. **Спавн (`SPAWN_INCUBATOR`, Фаза 3):** Лич ставит кокон на свободную клетку `FLOOR` строго в безопасном ядре окна (`dist_to_window_center <= window_radius - 1` и `dist_to_player >= 2`).
2. **Уничтожение (Срыв):**
   * **Шаг героя (Фаза 1):** шаг на клетку с Инкубатором мгновенно раздавливает его (`INCUBATOR_CRUSHED`), герой занимает клетку.
   * **Геометрия и Рикошет:** `PUSH_TREE`, сброс в `VOID` через `SHIFT_ROW` или прыжок Рикошета тоже уничтожают Инкубатор.
   * При уничтожении срабатывает `CBJamHazards.on_incubator_crushed()` (если взят контракт «Разрывная кладка» — наносит `1` урон и толкает на 1 клетку всех врагов в радиусе 1).
3. **Тик и вылупление (Фаза 2.5):**
   * Каждый ход `countdown -= 1`.
   * При `countdown <= 0` кокон лопается (`INCUBATOR_HATCHED`) и спавнит **усиленного врага биома** (`3 HP` вместо `2`, пометка `is_incubated = true` для костяного оттенка; в Лесу — `STALKER`, в Замке — `CHARGER`, в Темнице — `LEAPER`/`SENTINEL`).
   * Если взят контракт «Разрывная кладка» (`incubator_hatch_double == true`), на клетке кокона и ближайшей свободной соседней клетке вылупляются **2 врага**. Вылупившиеся враги не бьют в тот же ход — честный 1-ходовый красный телеграф начинается со следующего такта.

## 3. Четыре новых контракта (в `CBContractCatalog`)

| ID | Название | Категория | Цена | Текст для игрока | Поля в `CBContractRuleset` |
| :--- | :--- | :---: | :---: | :--- | :--- |
| `lightning_rod` | **Громоотвод** | `LICH_GLITCH` | `-1` | *«Молния сжигает тварей вдвое сильнее (2 урона), НО разряд живёт дольше и не угасает в пустоте за краем арены.»* | `ricochet_enemy_damage_bonus = 1`, `ricochet_ttl_delta += 4`, `ricochet_persist_offboard = true` |
| `grounding` | **Заземление** | `COMBAT` | `-2` | *«Молния больше не ранит тебя — при касании она отскакивает дальше. НО разряды угасают вдвое быстрее.»* | `ricochet_grounded_player = true`, `ricochet_ttl_delta -= 3` |
| `bone_cradle` | **Колыбель костей** | `LANDSCAPE` | `0` | *«Коконы иногда прорастают прямо из нового камня подземелья. Не успеешь растоптать — вылупится крепкая тварь.»* | `incubator_gen_chance = 0.035` *(строго при `incubators.size() < 2` и дистанции `2 .. window_radius - 1`)* |
| `shrapnel_clutch` | **Разрывная кладка** | `COMBAT` | `-1` | *«Раздавленный кокон разлетается осколками — ранит (1 урон) и отбрасывает всех тварей вокруг. НО созревший кокон выпускает сразу двух тварей.»* | `incubator_crush_blast = true`, `incubator_hatch_double = true` |

## 4. План делегирования на `/dsh-worker` (5 изолированных тикетов)

### Тикет 1: Структуры данных и 4 контракта
* **Scope:** `scripts/core/cb_types.gd`, `scripts/core/cb_world_state.gd`, `scripts/core/cb_contract_ruleset.gd`, `scripts/core/cb_contract_catalog.gd`
* **Задача:**
  1. Добавить `active_ricochet` (`Variant` / `Dictionary`) и `incubators: Array[Dictionary]` в `CBWorldState` (с очисткой в `reset_round()`).
  2. Добавить типы ходов Лича `SPAWN_RICOCHET`, `SPAWN_INCUBATOR` и события (`RICOCHET_SPAWNED`, `RICOCHET_JUMPED`, `RICOCHET_HIT_ENEMY`, `RICOCHET_FADED`, `INCUBATOR_SPAWNED`, `INCUBATOR_CRUSHED`, `INCUBATOR_HATCHED`) в `CBTypes`.
  3. Добавить 7 плоских полей из Раздела 3 в `CBContractRuleset` (сброс и `recompute()`) и 4 контракта в `CBContractCatalog` (с `min_biome`: `FOREST` для молнии, `CASTLE` для коконов, кроме `bone_cradle`, который может открываться с `FOREST`).
* **Приёмка:** Все существующие тесты зелёные.

### Тикет 2: Изолированный модуль `cb_jam_hazards.gd`
* **Scope (Создать):** `scripts/core/cb_jam_hazards.gd`
* **Задача:** Реализовать `class_name CBJamHazards extends RefCounted`:
  * `spawn_ricochet(state, anchor_pos, events)`
  * `compute_ricochet_next_target(state)` (эвристика Чебышёва `2`/`4`, приоритет опор)
  * `spawn_incubator(state, pos, events)`
  * `try_crush_incubator_at(state, pos, events, source)` (включая осколочный урон `1` + отброс `1` для `incubator_crush_blast`)
  * `tick_hazards(state, events)` (тик всех Инкубаторов с вылуплением 1 или 2 усиленных врагов + прыжок и заземление/отскок Рикошета).
* **Приёмка:** 0 зависимостей от `Node`/`SceneTree`, компилируется без предупреждений.

### Тикет 3: Точечные хуки в ядро (Резолвер, Лич, Генератор)
* **Scope:** `scripts/core/cb_turn_resolver.gd`, `scripts/core/cb_lich_abilities.gd`, `scripts/core/cb_lich_mind.gd`, `scripts/core/cb_forest_builder.gd`
* **Задача:**
  1. В `cb_turn_resolver.gd`: вызов `CBJamHazards.try_crush_incubator_at()` в Фазе 1 при шаге героя и при `PUSH_TREE`/`SHIFT_ROW`; вызов `CBJamHazards.tick_hazards()` в Фазе 2.5.
  2. В `cb_lich_abilities.gd` и `cb_lich_mind.gd`: добавить построение и оценку `SPAWN_RICOCHET` (доступно с `round_index >= 2`, если `active_ricochet == null`) и `SPAWN_INCUBATOR` (доступно с `biome >= CASTLE`, если `incubators.size() < 2`).
  3. В `cb_forest_builder.gd`: при `state.rules.incubator_gen_chance > 0.0` и `state.incubators.size() < 2` с малым шансом спавнить Инкубатор на свежевыросшей клетке `FLOOR` на дистанции `2 .. window_radius - 1` от героя.
* **Приёмка:** Рост каждого монолита не более чем на ~15–35 строк; все тесты зелёные.

### Тикет 4: 2.5D-визуализация (Рикошет + Инкубатор)
* **Scope:** `scripts/presentation/cb_board_view_3d.gd`, `scripts/presentation/cb_mesh_factory.gd`, `scripts/presentation/cb_sfx_player.gd`
* **Задача:**
  1. Рикошет: яркая голубо-фиолетовая сфера-искра над `active_ricochet.pos` (даже если `is_off_board == true`!) + тонкая жёлто-фиолетовая дуга-телеграф к `next_target`.
  2. Инкубатор: процедурный меш кокона в `CBMeshFactory` с `1..3` светящимися золотыми пипами (`countdown`) сверху; у вылупившихся врагов (`is_incubated == true`) — лёгкий костяной оттенок.
  3. Привязать существующие SFX на прыжок молнии, раскол и вылупление кокона.
* **Приёмка:** 0 orphan-нод, 0 ошибок в headless-режиме.

### Тикет 5: Автотесты и документация
* **Scope:** `tools/cb_verification_runner.gd`, `ARCHITECTURE.md` (или `spec_contract_branch_v1.md`)
* **Задача:** Добавить 6 новых headless-тестов:
  1. Прыжок Рикошета по эвристике к ближайшей опоре + урон врагу `-1 HP` (и `-2 HP` с «Громоотводом»).
  2. Заземление Рикошета при попадании в героя в базе vs отскок без урона с контрактом «Заземление» (`-2 Max HP`) и укороченным `ttl`.
  3. Off-board поведение Рикошета (радиус `4` при выпадении за окно + неугасание `ttl` с «Громоотводом»).
  4. Инкубатор: раздавливание шагом героя и ударом Рикошета (синергия двух слов).
  5. Инкубатор: вылупление усиленного врага (`3 HP`) на `countdown == 0` и двойное вылупление + осколочный взрыв с «Разрывной кладкой».
  6. «Колыбель костей»: спавн кокона при генерации соблюдает лимит `< 2` и безопасную дистанцию от игрока.
* **Приёмка:** 100% PASSED в обоих раннерах (`cb_verification_runner.gd` и `cb_boss_verification_runner.gd`).