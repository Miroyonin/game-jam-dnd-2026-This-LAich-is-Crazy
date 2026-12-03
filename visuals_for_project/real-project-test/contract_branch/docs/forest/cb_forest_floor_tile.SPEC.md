# SPEC: `cb_forest_floor_tile` (Тайлы пола лесного биома)

- **Тип:** `Shader 3D` + `Procedural Mesh`
- **Целевой слой / Назначение:** Процедурные 3D-тайлы пола биома `FOREST` (`1.0 × 1.0 × 0.45 м`) с островками травы и заросших кирпичей, граничными переходами, поворотом верхней грани, подсветкой `SKIP_WARNING` и плавным зимним переключением LUT.
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Геометрия (`CBForestVisuals.get_floor_mesh()`):** параллелепипед `1.0 × 1.0` с высотой `0.45 м` и верхней гранью строго на `y = 0.0` (совместимо с анимациями `TILES_CRUMBLED`, `TILES_GROWN`, `_ripple_tile` и акторами).
- **Детерминированная генерация (`CBForestVisuals.get_cell_floor_spec()`):**
  - Островки вариаций (`0` — трава, `1` — заросшие кирпичи) строятся по `FastNoiseLite` (`TYPE_SIMPLEX_SMOOTH`, `NOISE_FREQUENCY = 0.22`, `BRICKS_NOISE_THRESHOLD = 0.54`, `fractal_octaves = 2`) от координат `Vector2i` и `seed`, поэтому вид существующих тайлов не меняется при сдвиге скользящего окна.
  - Граничные колонки (`5..8`) выбираются по чистому полю шума 4 соседей; основные колонки (`0..4`) и поворот верхней грани (`0..3`, кратный `90°`) определяются хэшем клетки.
- **Шейдер (`cb_forest_floor_tile.gdshader`):**
  - Разделяет верхнюю грань (`is_top`), боковые грани (затемнение `u_side_shade` + верхняя половина UV `0.5`) и дно (`u_bottom_color`).
  - Квантует 6-ступенчатый grayscale-атлас `288×128` (`9×4` тайлов `32×32`) через 5 порогов `step()` в 6-цветный LUT (`TILES_LUT_COLORS`), с плавным переходом на `TILES_WINTER_LUT_COLORS` через `ImageTexture.update()` при ударе о новогоднее дерево.

## 2. Входные параметры (API)
### Uniforms (`cb_forest_floor_tile.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_tileset_tex` | `sampler2D` | `filter_nearest, repeat_disable` | — | Атлас пола `288×128` (`9×4`) |
| `u_palette_tex` | `sampler2D` | `source_color, filter_nearest` | — | `6×1` LUT-текстура пола (`tiles`) |
| `u_palette_size` | `float` | `hint_range(2.0, 16.0, 1.0)` | `6.0` | Количество цветов в LUT |
| `u_side_shade` | `float` | `hint_range(0.5, 1.0, 0.02)` | `0.82` | Затемнение боковых граней |
| `u_bottom_color` | `vec4` | `source_color` | `(0.078, 0.071, 0.094, 1.0)` | Цвет нижней грани (под цвет бездны) |
| `u_tile_col` | `float` | `hint_range(0.0, 8.0, 1.0)` | `0.0` | Колонка атласа (`0..4` — база, `5..8` — границы) |
| `u_variation` | `float` | `hint_range(0.0, 1.0, 1.0)` | `0.0` | Вариация (`0.0` — трава, `1.0` — кирпичи) |
| `u_rot_idx` | `float` | `hint_range(0.0, 3.0, 1.0)` | `0.0` | Поворот верхней грани (`0..3 × 90°`) |
| `u_warn_tint` | `float` | `hint_range(0.0, 1.0, 0.05)` | `0.0` | Сила подсветки `SKIP_WARNING` (`0.55`) |
| `u_warn_color` | `vec4` | `source_color` | `(0.306, 0.231, 0.361, 1.0)` | Цвет предупреждения `SKIP_WARNING` |

## 3. Бюджет производительности (`gl_compatibility`)
- **Текстурных выборок в `fragment()`:** 2 (`u_tileset_tex` + `u_palette_tex`).
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет.
- **Использование `discard`:** Нет (`unshaded`, `depth_draw_opaque`).
- **Сложность меша:** 12 треугольников на тайл, кэшированный `ArrayMesh` и пул `ShaderMaterial`.

## 4. Файлы модуля
- Шейдер: `contract_branch/shaders/cb_forest_floor_tile.gdshader`
- Контроллер: `contract_branch/scripts/presentation/cb_forest_visuals.gd`
- Ассет: `contract_branch/assets/forest/tileset_floor_forest_grayscale.png`
