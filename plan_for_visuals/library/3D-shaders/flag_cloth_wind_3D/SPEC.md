# SPEC: flag_cloth_wind_3D

- **Тип:** Shader 3D (`spatial`, `cull_disabled`)
- **Целевой слой / Назначение:** Вершинная симуляция ткани (флаги, баннеры, плащи, паруса) с закреплением у древка/верхнего края и аналитическим пересчётом нормалей в `vertex()` для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Режим рендера:** `blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_schlick_ggx` — ткань видна с обеих сторон без дублирования геометрии.
- **В `vertex()`:**
  - Маска закрепления `pin = pow(mix(UV.x, UV.y, u_pin_axis), u_pin_falloff)` фиксирует край у древка (`UV.x = 0`) или верхнего крепления (`UV.y = 0`).
  - Две бегущие волны синуса смещают вершины вдоль `NORMAL`, а производная волны наклоняет `NORMAL` для живых световых складок на ткани.
- **В `fragment()`:** 1 выборка `u_albedo_tex` с оттенком `u_tint`.

## 2. Входные параметры (API)
### Uniforms (`flag_cloth_wind_3D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_albedo_tex` | `sampler2D` | `source_color, filter_linear_mipmap, repeat_disable` | — | Текстура флага/ткани |
| `u_tint` | `lowp vec4` | `source_color` | `vec4(1.0)` | Оттенок ткани |
| `u_roughness` | `lowp float` | `hint_range(0.0, 1.0, 0.01)` | `0.85` | Шероховатость ткани |
| `u_pin_axis` | `lowp float` | `hint_range(0.0, 1.0, 1.0)` | `0.0` | Ось крепления: `0.0` — по `UV.x` (флаг), `1.0` — по `UV.y` (баннер/плащ) |
| `u_pin_falloff` | `mediump float` | `hint_range(0.5, 4.0, 0.1)` | `1.4` | Жёсткость у места крепления |
| `u_wave_amp` | `mediump float` | `hint_range(0.0, 0.8, 0.01)` | `0.22` | Амплитуда колебаний ткани |
| `u_wave_freq` | `mediump float` | `hint_range(1.0, 16.0, 0.5)` | `6.0` | Частота волн по ткани |
| `u_wave_speed` | `mediump float` | `hint_range(0.0, 15.0, 0.2)` | `5.0` | Скорость ветра |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 1 (`u_albedo_tex`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/3D-shaders/flag_cloth_wind_3D/flag_cloth_wind_3D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/3D-shaders/flag_cloth_wind_3D/test_flag_cloth_wind_3D.tscn`
