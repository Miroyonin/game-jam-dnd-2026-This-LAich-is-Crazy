# SPEC: speed_lines_anime_2D

- **Тип:** Shader 2D (`canvas_item`, `blend_mix`)
- **Целевой слой / Назначение:** Кинематографичные радиальные линии скорости, летящие от центра к краям экрана (с поддержкой привязки `u_inner_radius` к скорости и FOV камеры) без `hint_screen_texture` для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Без `hint_screen_texture`:** накладывается на полноэкранный `ColorRect` (`mouse_filter = IGNORE`), центр экрана прозрачен через `ALPHA`.
- **Потоковое движение от центра к краям:** `travel = fract(dist * u_streak_freq - TIME * u_stream_speed * spd_mul + phase)` перемещает штрихи наружу, а перспективное расширение угла луча от центра к краям создаёт иллюзию пространства.
- **Привязка к FOV и скорости (в контроллере/демо-сцене):** при росте скорости растёт FOV камеры (`base_fov` → `max_fov`), а `u_inner_radius` пропорционально уменьшается (`lerpf(0.75, 0.24, speed_norm)`), сужая свободное окно в центре.

## 2. Входные параметры (API)
### Uniforms (`speed_lines_anime_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_intensity` | `lowp float` | `hint_range(0.0, 1.0, 0.01)` | `0.85` | Общая видимость линий |
| `u_line_color` | `lowp vec4` | `source_color` | `vec4(1.0, 1.0, 1.0, 0.9)` | Цвет линий скорости |
| `u_line_count` | `mediump float` | `hint_range(16.0, 180.0, 2.0)` | `64.0` | Количество радиальных лучей |
| `u_inner_radius` | `mediump float` | `hint_range(0.1, 1.2, 0.02)` | `0.45` | Радиус чистой центральной зоны |
| `u_edge_softness` | `lowp float` | `hint_range(0.05, 0.8, 0.02)` | `0.30` | Плавность появления линий от центра |
| `u_stream_speed` | `mediump float` | `hint_range(0.2, 10.0, 0.1)` | `2.8` | Скорость вылета линий от центра к краям |
| `u_streak_freq` | `mediump float` | `hint_range(0.5, 6.0, 0.1)` | `1.6` | Плотность штрихов по радиусу |
| `u_streak_length` | `lowp float` | `hint_range(0.1, 0.9, 0.05)` | `0.55` | Длина каждого летящего штриха |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 0
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/speed_lines_anime_2D/speed_lines_anime_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/speed_lines_anime_2D/test_speed_lines_anime_2D.tscn`
