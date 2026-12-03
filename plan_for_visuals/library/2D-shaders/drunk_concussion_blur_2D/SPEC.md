# SPEC: drunk_concussion_blur_2D

- **Тип:** Shader 2D (`canvas_item`, для `SubViewportContainer` / `TextureRect`)
- **Целевой слой / Назначение:** Оптимизированная под WebGL 2.0 версия эффекта контузии, опьянения и пробуждения (волновое покачивание UV, двоение в глазах, 4-точечное размытие и виньетка) вместо 26-выборочного `wakeup_blur` для `gl_compatibility`
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- Оптимизация референса `wakeup_blur.gdshader`:
  - Работает по `TEXTURE` из `SubViewportContainer` (без `hint_screen_texture`).
  - Вместо цикла `5×5` (25 выборок) используется **4-точечный диагональный Kawase-blur** + 1 выборка двоения в глазах (**5 выборок** суммарно вместо 26).
  - Добавлено волновое покачивание UV (`u_sway_amp`, `u_sway_speed`) и тёмная виньетка (`u_vignette`).

## 2. Входные параметры (API)
### Uniforms (`drunk_concussion_blur_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_blur_strength` | `mediump float` | `hint_range(0.0, 6.0, 0.1)` | `2.5` | Радиус размытия (в текселях) |
| `u_double_vision` | `mediump float` | `hint_range(0.0, 0.04, 0.001)` | `0.014` | Амплитуда двоения в глазах |
| `u_double_mix` | `lowp float` | `hint_range(0.0, 0.6, 0.02)` | `0.32` | Прозрачность двойного контура |
| `u_sway_amp` | `mediump float` | `hint_range(0.0, 0.04, 0.001)` | `0.012` | Амплитуда волнового покачивания |
| `u_sway_speed` | `mediump float` | `hint_range(0.0, 8.0, 0.1)` | `2.4` | Скорость покачивания |
| `u_vignette` | `lowp float` | `hint_range(0.0, 1.0, 0.02)` | `0.45` | Сила тёмной виньетки |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 5 (`4` blur + `1` double vision)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/drunk_concussion_blur_2D/drunk_concussion_blur_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/drunk_concussion_blur_2D/test_drunk_concussion_blur_2D.tscn`
