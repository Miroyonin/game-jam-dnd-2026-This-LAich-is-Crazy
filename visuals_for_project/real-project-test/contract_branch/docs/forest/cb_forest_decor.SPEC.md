# SPEC: `cb_forest_decor` (Декоративная трава и галька на тайлах пола)

- **Тип:** `Shader 3D` + `Procedural Mesh`
- **Целевой слой / Назначение:** Мелкие декоративные элементы (`TileType.FLOOR` лесного биома): пучки травы (`224×32`, 7 колонок) и мелкая галька (`128×32`, 4 колонки) по краям проходимых клеток, не перекрывающие центр тайла и игровые маркеры.
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Геометрия (`CBForestVisuals.get_decor_mesh()`):** квадратный `1:1` `ArrayMesh`-квад (`DECOR_SIZE = 0.52 м`) с опорой на `y = 0.0` и наклоном `PROP_TILT_DEG = -32.0°` к камере.
- **Размещение (`CBForestVisuals.get_cell_decor_specs()`):**
  - Генерируется только на `TileType.FLOOR` (никогда на ловушках, маяках, порталах и `SKIP_WARNING`).
  - На травяных тайлах (`variation == 0`, шанс `GRASS_DECOR_CHANCE = 0.85`) спавнится 1–2 элемента по углам клетки (`|x|, |z| ∈ [0.18, 0.34]`, преобладает трава); на кирпичных (`variation == 1`, шанс `BRICK_DECOR_CHANCE = 0.25`) — 1 элемент (преобладает галька).
- **Шейдер и палитры:** переиспользует `cb_forest_prop_crossed.gdshader` с параметрами `u_atlas_cols = 7.0` (`wind_weight = 0.7`) для травы и `u_atlas_cols = 4.0` (`wind_weight = 0.0`) для гальки, и раздельными LUT (`DECOR_GRASS_LUT_COLORS` / `DECOR_LILROCKS_LUT_COLORS`).

## 2. Входные параметры (API)
### Константы (`CBForestVisuals`)
| Имя | Тип | По умолчанию | Описание |
| :--- | :--- | :--- | :--- |
| `DECOR_SIZE` | `float` | `0.52` | Размер квада декора (`1:1`) |
| `GRASS_DECOR_CHANCE` | `float` | `0.85` | Вероятность декора на травяном тайле |
| `BRICK_DECOR_CHANCE` | `float` | `0.25` | Вероятность декора на кирпичном тайле |
| `DECOR_GRASS_LUT_COLORS` | `Array[String]` | 6 hex-цветов | Отдельная LUT-палитра травы |
| `DECOR_LILROCKS_LUT_COLORS` | `Array[String]` | 6 hex-цветов | Отдельная LUT-палитра гальки |

## 3. Бюджет производительности (`gl_compatibility`)
- **Текстурных выборок в `fragment()`:** 2 (`u_props_tex` + `u_palette_tex`).
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет.
- **Использование `discard`:** Нет (`ALPHA_SCISSOR_THRESHOLD = 0.5`, `unshaded`).
- **Сложность меша:** 2 треугольника на элемент, кэшированные меши и материалы.

## 4. Файлы модуля
- Шейдер: `contract_branch/shaders/cb_forest_prop_crossed.gdshader`
- Контроллер: `contract_branch/scripts/presentation/cb_forest_visuals.gd`
- Ассеты: `contract_branch/assets/forest/grass_atlas_forest_grayscale.png`, `contract_branch/assets/forest/lilrocks_atlas_forest_grayscale.png`
