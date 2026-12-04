# Спецификация механик 2.5D-пропов (`PROP_MECHANIC.md`)

Документ фиксирует обязательные правила поведения 2.5D-пропов (`CBTypes.TileType.TREE` и будущих декоративных/препятствующих пропов) на игровой арене при взаимодействии с камерой, телекинезом Лича и перестройкой сетки.

---

## Базовые правила (сформулированы по итогам реализации Леса)

### 1. Пропы не должны менять вариацию при перемещении Личем
- **Требование:** При `SWAP`, `PUSH`, `GRAVITY_PULL`, телекинезе или сдвиге скользящего окна проп должен сохранять свой исходный спрайт (`sprite`), отражение (`flip_x`), масштаб (`scale`) и фазу (`phase`), а не пересчитываться заново по новой координате `cell`.
- **Реализация:**
  - `CBArenaView3D._tree_prop_specs` хранит `prop_spec` по координатам `cell`.
  - `_propagate_tree_prop_specs(state, events)` переносит `prop_spec` вслед за объектом при перемещениях (`SWAP`, `PUSH`, `GRAVITY_PULL`, `TELEKINESIS`, `COMPRESS`, `SPLIT`).
  - `CBMeshFactory.create_tile_node(...)` принимает `prop_spec_override` и записывает `root.set_meta("prop_spec_key", CBForestVisuals.get_prop_spec_key(prop_spec))`.
- **Статус:**
  - **Лес (`ForestProp`):** подтверждено, работает.
  - **Замок (`CastleProp`):** было упущено при первичном подключении, исправлено (`prop_spec_override`, `_tree_prop_specs`, `prop_spec_key`).

### 2. Анимация перемещения пропов должна соответствовать тому, что они 2.5D-спрайты, а не 3D-объекты
- **Требование:**
  - При орбите камеры 2.5D-спрайт (и связанные с ним элементы, например `BrazierHalo`) поворачивается вслед за камерой (`_apply_orbit_to_tile_node`).
  - При захвате и переносе телекинезом включается фиолетовый контур удержания (`u_lich_hold`), вертикальное парение/покачивание и частицы телекинеза (`LichLiftParticles`).
  - При прыжке/сдвиге/обмене используется 2.5D-наклон в экранной плоскости камеры (`rotate_input_dir` + squash-and-stretch `scale`), а не 3D-кувырок вокруг мировых осей.
  - При загораживании героя поддерживается `u_occlude_fade` (Bayer-дизеринг).
- **Реализация:**
  - Единый хелпер `CBForestVisuals.get_prop_mesh_node(tree_v)` находит `ForestProp` или `CastleProp`.
  - `set_prop_lich_hold`, `set_prop_lich_hold_value`, `set_prop_occlude_fade` и все проверки `is_25d_sprite` в `CBArenaView3D` используют `get_prop_mesh_node`.
- **Статус:**
  - **Лес (`ForestProp`):** подтверждено, работает.
  - **Замок (`CastleProp`):** изначально **не выполнялось** (везде проверялось только имя `"ForestProp"`, из-за чего пропы замка не получали контур телекинеза, не поворачивались при орбите и двигались/падали по 3D-ветке). Исправлено через `get_prop_mesh_node`, `u_lich_hold` (с левитацией в `vertex()`) и `u_occlude_fade` в `cb_castle_prop.gdshader`.

### 3. При отправке объекта Личем за пределы поля проп падает в бездну, не дублируясь
- **Требование:**
  - При выталкивании за край поля (`PUSH_FALL` / `ERASE` или перемещении в клетку вне текущего `_tile_nodes`) проп не остаётся на прежней клетке и не спавнится в двух экземплярах: его `prop_spec` переносится в `_falling_tree_specs`, узел удаляется из сетки, а в `_fx_root` проигрывается однократная анимация полёта и падения в бездну с тем же `saved_spec` и с 2.5D-физикой падения.
- **Реализация:**
  - `_propagate_tree_prop_specs` переносит `prop_spec` в `_falling_tree_specs` и удаляет из `_tree_prop_specs`.
  - `_spawn_falling_tree_fx` и `_spawn_moved_tree_abyss_fx` используют `saved_spec` и проверяют `is_25d_sprite` через `get_prop_mesh_node`.
- **Статус:**
  - **Лес (`ForestProp`):** подтверждено, работает.
  - **Замок (`CastleProp`):** отсутствие дублирования работало, но падение шло по 3D-ветке без `u_lich_hold` и с 3D-поворотом `rotation_degrees:z`. Исправлено через `get_prop_mesh_node`.

---

## Дополнительные визуальные требования к живым пропам (атмосфера)
- **Лес:** покачивание кроны от ветра (`cb_forest_prop_crossed.gdshader`) + падающие листья (`create_leaf_particles`).
- **Замок (жаровни):**
  - Анимация градиента пламени по белой маске (`#DDD17B -> #FFFFFF`) + периодическое горизонтальное покачивание/смещение пикселей пламени в `cb_castle_prop.gdshader` (при неподвижной чаше жаровни).
  - Фейковый свет (`BrazierFloorGlow`, `BrazierHalo` с `cb_brazier_fakelight.gdshader`).
  - Восходящие частицы искр/пламени (`BrazierEmberParticles` в `CBCastleVisuals.create_brazier_ember_particles()`).
