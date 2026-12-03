# SPEC: heatmap_thermal_vision_2D

- **Тип:** Shader 2D (`canvas_item`, для `SubViewportContainer` / `TextureRect`)
- **Целевой слой / Назначение:** Оптимизированный под WebGL 2.0 пост-эффект инфракрасного тепловизора (FLIR): холодная сине-голубая палитра с мировыми тепловыми пятнами (привязанными к углам камеры) и выделением горячих целей без тяжёлого 3D FBM и `if/else` для `gl_compatibility`
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- Оптимизированная версия референса `thermal_screen.gdshader`:
  - Читает `TEXTURE` из `SubViewportContainer` (без `hint_screen_texture`).
  - Вместо 24 вызовов 3D-хэша `thermal_fbm3` на пиксель мировой луч `ray_world` проецируется на сферические координаты и сэмплируется **1 выборкой** бесшовного 2D-шума `u_patch_noise_tex` (`filter_linear, repeat_enable`).
  - Все вложенные `if/else` для 5-ступенчатой холодной палитры и горячего спектра заменены на безветвящиеся `smoothstep()` и `mix()`.

## 2. Входные параметры (API)
### Uniforms (`heatmap_thermal_vision_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_patch_noise_tex` | `sampler2D` | `filter_linear, repeat_enable` | — | Бесшовный 2D-шум тепловых пятен |
| `u_camera_yaw_rad` | `highp float` | — | `0.0` | Угол поворота камеры (Yaw, рад) |
| `u_camera_pitch_rad` | `highp float` | — | `-0.1` | Наклон камеры (Pitch, рад) |
| `u_camera_fov_deg` | `mediump float` | `hint_range(20.0, 120.0, 1.0)` | `75.0` | Угол обзора камеры |
| `u_patch_scale` | `mediump float` | `hint_range(1.0, 24.0, 0.5)` | `6.0` | Масштаб неподвижных мировых пятен |
| `u_patch_strength` | `lowp float` | `hint_range(0.0, 1.0, 0.02)` | `0.35` | Выраженность тепловых пятен |
| `u_scanline_strength` | `lowp float` | `hint_range(0.0, 0.2, 0.01)` | `0.04` | Контраст микро-строк сенсора |
| `u_sensor_noise` | `lowp float` | `hint_range(0.0, 0.15, 0.005)` | `0.025` | Шум матрицы |
| `u_intensity` | `lowp float` | `hint_range(0.0, 1.0, 0.02)` | `1.0` | Смешивание с оригиналом (`0.0` — выкл) |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 2 (`TEXTURE` + `u_patch_noise_tex`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/heatmap_thermal_vision_2D/heatmap_thermal_vision_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/heatmap_thermal_vision_2D/test_heatmap_thermal_vision_2D.tscn`
