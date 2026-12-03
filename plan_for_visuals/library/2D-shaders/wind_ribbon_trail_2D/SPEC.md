# SPEC: wind_ribbon_trail_2D

- **Тип:** Shader 2D (`canvas_item`, `blend_mix` / `blend_add`)
- **Целевой слой / Назначение:** Анимированные ленты ветра и воздушные потоки на `Line2D` или вытянутых квадах без текстурных выборок для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- Предназначен для `Line2D` (`texture_mode = LINE_TEXTURE_STRETCH`) или вытянутых `ColorRect`, где `UV.x` идёт вдоль потока (`0..1`), а `UV.y` — поперёк толщины ленты (`0..1`).
- **В `vertex()`:** синусоидальная волна `sin(UV.x * u_wave_freq - TIME * u_wave_speed + u_phase_offset)` плавно изгибает геометрию ленты по `Y`.
- **В `fragment()`:**
  - По `UV.x` непрерывно бежит сгусток потока `travel = fract(v_uv.x - TIME * u_flow_speed + u_phase_offset)`.
  - Прозрачность формируется произведением продольной огибающей шлейфа, поперечного профиля толщины `1.0 - abs(v_uv.y - 0.5) * 2.0` и мягкого затухания на концах линии `sin(v_uv.x * PI)` — без текстур и `discard`.

## 2. Входные параметры (API)
### Uniforms (`wind_ribbon_trail_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_wind_color` | `lowp vec4` | `source_color` | `vec4(0.85, 0.95, 1.0, 0.55)` | Цвет и прозрачность ленты ветра |
| `u_flow_speed` | `mediump float` | `hint_range(0.05, 4.0, 0.05)` | `0.75` | Скорость пролёта шлейфа по ленте |
| `u_streak_length` | `lowp float` | `hint_range(0.1, 0.95, 0.05)` | `0.55` | Длина видимого сегмента потока |
| `u_wave_amp` | `mediump float` | `hint_range(0.0, 40.0, 0.5)` | `10.0` | Амплитуда волнового изгиба в `vertex()` (px) |
| `u_wave_freq` | `mediump float` | `hint_range(0.5, 16.0, 0.5)` | `6.0` | Частота волн вдоль ленты |
| `u_wave_speed` | `mediump float` | `hint_range(0.0, 12.0, 0.2)` | `4.0` | Скорость волны |
| `u_phase_offset` | `mediump float` | `hint_range(0.0, 6.28, 0.1)` | `0.0` | Индивидуальный сдвиг фазы |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 0
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/wind_ribbon_trail_2D/wind_ribbon_trail_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/wind_ribbon_trail_2D/test_wind_ribbon_trail_2D.tscn`
