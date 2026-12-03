# SPEC: outline_hull_3D

- **Тип:** Shader 3D (`spatial`, `next_pass`)
- **Целевой слой / Назначение:** Универсальная контурная обводка методом Inverted Hull (`cull_front`, `unshaded`) для подключения в `next_pass` любого 3D-материала (`toon_shading_3D`, `lut_palette_swap_3D`, `matcap_baked_lit_3D`) в `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Режим рендера:** `cull_front, unshaded, depth_draw_opaque`.
- **В `vertex()`:** вершины смещаются вдоль `NORMAL` на величину `u_outline_width`. При включённом `u_distance_scale = 1.0` толщина масштабируется от расстояния до камеры (`MODELVIEW_MATRIX`), чтобы контур оставался читаемым на средней дистанции.
- **В `fragment()`:** выводится плоский цвет `u_outline_color.rgb` без текстурных выборок и освещения.
- *Примечание:* для корректной работы без разрыва рёбер рекомендуется использовать меши со сглаженными нормалями.

## 2. Входные параметры (API)
### Uniforms (`outline_hull_3D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_outline_color` | `lowp vec4` | `source_color` | `vec4(0.06, 0.06, 0.09, 1.0)` | Цвет контурной обводки |
| `u_outline_width` | `mediump float` | `hint_range(0.001, 0.15, 0.002)` | `0.035` | Толщина обводки в локальных единицах |
| `u_distance_scale` | `lowp float` | `hint_range(0.0, 1.0, 1.0)` | `1.0` | Компенсация толщины по расстоянию до камеры (`0` — выкл, `1` — вкл) |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 0
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/3D-shaders/outline_hull_3D/outline_hull_3D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/3D-shaders/toon_and_outline_3D/test_toon_and_outline_3D.tscn`
