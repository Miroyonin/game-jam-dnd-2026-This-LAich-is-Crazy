# SPEC: retro_ps1_vertex_3D

- **Тип:** Shader 3D (`spatial`)
- **Целевой слой / Назначение:** Комбинированный ретро-шейдер в стиле PS1: привязка вершин к экранной сетке (`Vertex Snapping`), вершинный туман по дистанции (`Vertex Fog`) и `filter_nearest` текстурирование для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[x] PROFILED`

## 1. Визуальная и математическая модель
- **В `vertex()`:**
  - **Vertex Snapping:** вершина переводится в clip-space (`PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0)`), её NDC-координаты округляются к виртуальной сетке `u_snap_res` (например `160×120`), и результат записывается в `POSITION` (с плавным смешиванием `u_snap_strength`).
  - **Vertex Fog:** вычисляется дистанция до камеры `length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)` и коэффициент тумана `v_fog_t = smoothstep(u_fog_start, u_fog_end, dist)`.
- **В `fragment()`:**
  - 1 выборка `u_albedo_tex` (`filter_nearest, repeat_enable`) без фильтрации.
  - Альбедо смешивается с цветом тумана `u_fog_color` по `v_fog_t` без `hint_depth_texture` и ветвлений.

## 2. Входные параметры (API)
### Uniforms (`retro_ps1_vertex_3D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_albedo_tex` | `sampler2D` | `source_color, filter_nearest, repeat_enable` | — | Пиксельная / low-res альбедо-текстура |
| `u_tint` | `lowp vec4` | `source_color` | `vec4(1.0)` | Оттенок материала |
| `u_snap_res` | `highp vec2` | — | `vec2(160.0, 120.0)` | Разрешение виртуальной сетки привязки вершин |
| `u_snap_strength` | `lowp float` | `hint_range(0.0, 1.0, 0.05)` | `1.0` | Сила эффекта дрожания вершин (`0.0` — выкл) |
| `u_fog_color` | `lowp vec4` | `source_color` | `vec4(0.10, 0.12, 0.16, 1.0)` | Цвет вершинного тумана |
| `u_fog_start` | `highp float` | `hint_range(0.0, 50.0, 0.5)` | `4.0` | Дистанция начала тумана |
| `u_fog_end` | `highp float` | `hint_range(1.0, 100.0, 0.5)` | `16.0` | Дистанция полного затухания в туман |
| `u_fog_strength` | `lowp float` | `hint_range(0.0, 1.0, 0.05)` | `1.0` | Максимальная плотность тумана |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 1 (`u_albedo_tex`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/3D-shaders/retro_ps1_vertex_3D/retro_ps1_vertex_3D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/3D-shaders/retro_ps1_vertex_3D/test_retro_ps1_vertex_3D.tscn`
