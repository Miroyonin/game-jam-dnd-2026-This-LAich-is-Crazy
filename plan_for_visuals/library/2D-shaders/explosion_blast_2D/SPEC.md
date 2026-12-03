# SPEC: explosion_blast_2D

- **Тип:** Shader 2D (`canvas_item`, `blend_mix`)
- **Целевой слой / Назначение:** Однопроходный 2D-взрыв (`u_progress` 0→1) на одном кваде: вспышка ядра, огненная волна с рваными краями по шуму и распад в дым без `discard` для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **В `fragment()`:**
  - Расстояние от центра `r = length(v_uv * 2.0 - 1.0)` искажается 1 выборкой бесшовного шума `u_noise_tex` (`distorted_r = r + (noise - 0.5) * u_noise_strength`).
  - Нелинейное расширение фронта: `radius = (1.0 - pow(1.0 - u_progress, 2.5)) * u_max_radius`.
  - Ядро (`u_core_color`), огненная фаза (`u_fire_color`) и остывающий дым (`u_smoke_color`) плавно сменяют друг друга по `u_progress`, а эрозия краёв шумом переводит `ALPHA` в `0.0` без `discard`.

## 2. Входные параметры (API)
### Uniforms (`explosion_blast_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_noise_tex` | `sampler2D` | `filter_linear, repeat_enable` | — | Бесшовная текстура шума для рваного фронта |
| `u_progress` | `mediump float` | `hint_range(0.0, 1.0, 0.01)` | `0.0` | Прогресс взрыва (`0.0` — старт, `1.0` — распад) |
| `u_max_radius` | `mediump float` | `hint_range(0.3, 1.0, 0.01)` | `0.88` | Максимальный радиус облака |
| `u_noise_strength` | `mediump float` | `hint_range(0.0, 0.6, 0.02)` | `0.28` | Амплитуда рваности краёв |
| `u_seed` | `mediump float` | `hint_range(0.0, 100.0, 0.1)` | `0.0` | Сид сдвига шума (уникальная форма каждого взрыва) |
| `u_core_color` | `lowp vec4` | `source_color` | `vec4(1.0, 0.96, 0.65, 1.0)` | Цвет горячей вспышки ядра |
| `u_fire_color` | `lowp vec4` | `source_color` | `vec4(1.0, 0.38, 0.06, 1.0)` | Цвет огненной волны |
| `u_smoke_color` | `lowp vec4` | `source_color` | `vec4(0.18, 0.17, 0.20, 0.85)` | Цвет дымового облака |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 1 (`u_noise_tex`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/explosion_blast_2D/explosion_blast_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/explosion_blast_2D/test_explosion_blast_2D.tscn`
