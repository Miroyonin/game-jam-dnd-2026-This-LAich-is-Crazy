# SPEC: scrolling_noise_erosion_3D

- **Тип:** Shader 3D (`spatial`)
- **Целевой слой / Назначение:** Оптимизированный 3D-эффект огня, факелов и дыма на биллбордах, перекрещённых плоскостях и конусах через скроллинг шума и мягкую эрозию (dissolve) для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Режим рендера:** `blend_mix, depth_draw_never, cull_disabled, unshaded` — исключает артефакты взаимного перекрытия перекрещённых плоскостей и не требует освещения.
- **В `vertex()`:**
  - Вычисляются `v_uv` и скроллируемые координаты шума `v_noise_uv = UV * u_noise_scale + u_scroll_speed * TIME`.
  - Опционально (при `u_billboard = 1.0`) матрица `MODELVIEW_MATRIX` без ветвлений переводится в режим camera-facing billboard.
- **В `fragment()`:**
  - Выполняется выборка бесшовного шума `u_noise_tex` (`filter_linear, repeat_enable`) и опциональной маски `u_mask_tex`.
  - UV искажаются пропорционально высоте `(1.0 - v_uv.y)`.
  - К итоговой маске применяется мягкая эрозия через `smoothstep(u_erosion - u_softness, u_erosion + u_softness, ...)` в `ALPHA` — без `discard` (сохраняется Early-Z) и без `hint_depth_texture`.

## 2. Входные параметры (API)
### Uniforms (`scrolling_noise_erosion_3D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_noise_tex` | `sampler2D` | `filter_linear, repeat_enable` | — | Бесшовная текстура шума (канал R) |
| `u_mask_tex` | `sampler2D` | `filter_linear, repeat_disable` | — | Опциональная маска формы (при `u_procedural_mask < 1.0`) |
| `u_noise_scale` | `mediump vec2` | — | `vec2(1.5, 1.8)` | Масштаб тайлинга шума |
| `u_scroll_speed` | `mediump vec2` | — | `vec2(0.05, 0.7)` | Скорость скроллинга шума |
| `u_distortion_strength` | `mediump float` | `hint_range(0.0, 0.5, 0.01)` | `0.15` | Сила UV-искажения |
| `u_billboard` | `lowp float` | `hint_range(0.0, 1.0, 1.0)` | `0.0` | `0.0` — геометрия меша, `1.0` — биллборд к камере |
| `u_procedural_mask` | `lowp float` | `hint_range(0.0, 1.0, 0.01)` | `1.0` | Доля процедурной маски факела/дыма |
| `u_erosion` | `lowp float` | `hint_range(0.0, 1.0, 0.01)` | `0.35` | Порог растворения (erosion/dissolve) |
| `u_softness` | `lowp float` | `hint_range(0.01, 0.5, 0.01)` | `0.18` | Мягкость границы растворения |
| `u_core_color` | `lowp vec4` | `source_color` | `vec4(1.0, 0.92, 0.45, 1.0)` | Цвет ядра |
| `u_edge_color` | `lowp vec4` | `source_color` | `vec4(0.95, 0.28, 0.05, 1.0)` | Цвет внешней кромки |
| `u_emission_boost` | `mediump float` | `hint_range(0.5, 3.0, 0.05)` | `1.4` | Множитель яркости (`unshaded`) |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 2 (`u_noise_tex` + `u_mask_tex`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют (`smoothstep`, `mix`, `clamp`)

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/3D-shaders/scrolling_noise_erosion_3D/scrolling_noise_erosion_3D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/3D-shaders/scrolling_noise_erosion_3D/test_scrolling_noise_3D.tscn`
