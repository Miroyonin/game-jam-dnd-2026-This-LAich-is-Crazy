# SPEC: `cb_forest_prop` (Функциональные пропы леса: деревья и камни)

- **Тип:** `Shader 3D` + `Procedural Mesh`
- **Целевой слой / Назначение:** 2.5D-препятствия `TileType.TREE` в лесном биоме: обычные деревья, редкое новогоднее дерево с градиентной маской украшений и камни со своими раздельными LUT-палитрами.
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Геометрия (`CBForestVisuals.get_prop_mesh()`):** одиночный вертикальный `ArrayMesh`-квад `1:2` (`PROP_WIDTH = 1.05`, `PROP_HEIGHT = 2.10 м`) с нижней опорой на `y = 0.0` и наклоном `PROP_TILT_DEG = -32.0°` к ортографической камере `ArenaCamera`.
- **Выбор типа и колонки (`CBForestVisuals.get_cell_tree_prop_spec()`):**
  - Атлас `props_atlas_forest_grayscale.png` (`320×64`, `10` колонок по `32×64` px).
  - С шансом `ROCK_PROP_CHANCE = 0.30` выбирается камень (`5..9`, категория `"rocks"`, `wind = 0.0`).
  - Иначе выбирается дерево (категория `"trees"`, `wind = 1.0`): редкое новогоднее дерево (`col = 4`, шанс `NEW_YEAR_TREE_CHANCE`) или обычное дерево (`0..3`).
- **Вершинный ветер и маска `#dedede` (`cb_forest_prop_crossed.gdshader`):**
  - В `vertex()` верхняя часть квада (`1.0 - UV.y`) плавно покачивается по `sin(TIME * u_wind_speed + u_wind_phase * TAU) * u_wind_weight`.
  - Во `fragment()` 6 стандартных оттенков серого мапятся в раздельный LUT (`TREES_LUT_COLORS` / `TREES_WINTER_LUT_COLORS` или `ROCKS_LUT_COLORS`), а пиксели маски `#dedede` (`tex.r >= u_ny_mask_threshold`) заливаются вертикальным градиентом `u_ny_top_color → u_ny_bottom_color` (жёлтый → красный).

## 2. Входные параметры (API)
### Uniforms (`cb_forest_prop_crossed.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_props_tex` | `sampler2D` | `filter_nearest, repeat_disable` | — | Атлас `320×64` (10 колонок) |
| `u_palette_tex` | `sampler2D` | `source_color, filter_nearest` | — | `6×1` LUT-текстура (`trees` или `rocks`) |
| `u_palette_size` | `float` | `hint_range(2.0, 16.0, 1.0)` | `6.0` | Размер LUT-палитры |
| `u_atlas_cols` | `float` | `hint_range(1.0, 32.0, 1.0)` | `10.0` | Число колонок в атласе |
| `u_ny_top_color` | `vec4` | `source_color` | `(1.0, 0.88, 0.22, 1.0)` | Верхний цвет маски новогоднего дерева |
| `u_ny_bottom_color` | `vec4` | `source_color` | `(0.90, 0.20, 0.22, 1.0)` | Нижний цвет маски новогоднего дерева |
| `u_ny_mask_threshold` | `float` | `hint_range(0.55, 0.85, 0.01)` | `0.70` | Порог отсечения маски `#dedede` |
| `u_sprite_col` | `float` | `hint_range(0.0, 9.0, 1.0)` | `0.0` | Индекс спрайта в атласе |
| `u_wind_phase` | `float` | `hint_range(0.0, 1.0, 0.05)` | `0.0` | Индивидуальная фаза ветра |
| `u_wind_weight` | `float` | `hint_range(0.0, 1.0, 0.1)` | `1.0` | Вес ветра (`1.0` деревья, `0.0` камни) |
| `u_wind_speed` | `float` | `hint_range(0.0, 8.0, 0.1)` | `2.0` | Скорость ветра |
| `u_wind_strength` | `float` | `hint_range(0.0, 0.3, 0.005)` | `0.045` | Амплитуда ветра |

## 3. Бюджет производительности (`gl_compatibility`)
- **Текстурных выборок в `fragment()`:** 2 (`u_props_tex` + `u_palette_tex`).
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет.
- **Использование `discard`:** Нет (`ALPHA_SCISSOR_THRESHOLD = 0.5`, `unshaded`).
- **Сложность меша:** 2 треугольника (1 квад), кэшированные `ShaderMaterial` по бакетам.

## 4. Файлы модуля
- Шейдер: `contract_branch/shaders/cb_forest_prop_crossed.gdshader`
- Контроллер: `contract_branch/scripts/presentation/cb_forest_visuals.gd`
- Ассет: `contract_branch/assets/forest/props_atlas_forest_grayscale.png`
