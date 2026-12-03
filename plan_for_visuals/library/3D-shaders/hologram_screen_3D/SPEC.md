# SPEC: hologram_screen_3D

- **Тип:** Shader 3D (`spatial`, `unshaded`)
- **Целевой слой / Назначение:** 3D-голограмма, силовое поле или сбойный экран 3D-монитора (сканлайны, Fresnel-контур, редкий вершинный глитч без `discard`) для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[x] PROFILED`

## 1. Визуальная и математическая модель
- **Режим рендера:** `blend_mix, depth_draw_opaque, cull_disabled, unshaded`.
- **В `vertex()`:**
  - Передаётся мировая высота `v_world_y` для ровных горизонтальных сканлайнов независимо от UV-развёртки.
  - Периодический вершинный глитч (`step()` по синусу + строковый хэш) кратковременно сдвигает `VERTEX.x` при сбое сигнала.
- **В `fragment()`:**
  - Опциональная 1 выборка `u_albedo_tex` (`u_use_texture`) для экранов 3D-мониторов.
  - Двусторонний Fresnel (`abs(dot(NORMAL, VIEW))`) подсвечивает контур голограммы и повышает непрозрачность краёв через `ALPHA` без `discard`.

## 2. Входные параметры (API)
### Uniforms (`hologram_screen_3D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_albedo_tex` | `sampler2D` | `source_color, filter_linear_mipmap, repeat_enable` | — | Опциональная текстура для 3D-монитора |
| `u_use_texture` | `lowp float` | `hint_range(0.0, 1.0, 1.0)` | `0.0` | `0.0` — чистая голограмма, `1.0` — экран с текстурой |
| `u_holo_color` | `lowp vec4` | `source_color` | `vec4(0.18, 0.85, 1.0, 0.85)` | Основной цвет голограммы |
| `u_rim_color` | `lowp vec4` | `source_color` | `vec4(0.65, 0.96, 1.0, 1.0)` | Цвет Fresnel-контура |
| `u_fresnel_power` | `mediump float` | `hint_range(0.5, 6.0, 0.1)` | `2.2` | Резкость Fresnel-контура |
| `u_rim_strength` | `lowp float` | `hint_range(0.0, 2.0, 0.05)` | `1.1` | Яркость контура |
| `u_base_alpha` | `lowp float` | `hint_range(0.0, 1.0, 0.02)` | `0.25` | Базовая прозрачность центра |
| `u_scanline_freq` | `mediump float` | `hint_range(5.0, 150.0, 1.0)` | `45.0` | Частота сканлайнов в мировых единицах |
| `u_scanline_speed` | `mediump float` | `hint_range(-20.0, 20.0, 0.5)` | `6.0` | Скорость движения сканлайнов |
| `u_glitch_amp` | `mediump float` | `hint_range(0.0, 0.3, 0.005)` | `0.04` | Амплитуда вершинного глитча |
| `u_glitch_speed` | `mediump float` | `hint_range(0.0, 20.0, 0.5)` | `7.5` | Частота импульсов глитча |
| `u_emission_boost` | `mediump float` | `hint_range(0.5, 3.0, 0.05)` | `1.25` | Множитель яркости |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 1 (`u_albedo_tex`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/3D-shaders/hologram_screen_3D/hologram_screen_3D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/3D-shaders/hologram_screen_3D/test_hologram_screen_3D.tscn`
