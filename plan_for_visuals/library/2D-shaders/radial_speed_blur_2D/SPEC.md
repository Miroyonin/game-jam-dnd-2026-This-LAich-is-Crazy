# SPEC: radial_speed_blur_2D

- **Тип:** Shader 2D (`canvas_item`, для `SubViewportContainer` / `TextureRect`)
- **Целевой слой / Назначение:** Лёгкое 4-точечное радиальное размытие (Radial Zoom Blur) к краям экрана при высокой скорости, рывке или ударе без `hint_screen_texture` для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- Читает `TEXTURE` из `SubViewportContainer` (без копирования экрана).
- **В `fragment()`:**
  - Вычисляется вектор от центра фокуса `dir = v_uv - u_center` и маска чистой центральной зоны `edge_mask = smoothstep(u_inner_radius, 1.0, length(dir) * 2.0)`.
  - Выполняются 4 развёрнутых выборки вдоль `dir` (без цикла), что даёт плавное туннельное размытие на периферии, сохраняя центр кадра резким.

## 2. Входные параметры (API)
### Uniforms (`radial_speed_blur_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_intensity` | `lowp float` | `hint_range(0.0, 1.0, 0.01)` | `0.75` | Общая сила эффекта |
| `u_blur_power` | `mediump float` | `hint_range(0.0, 0.25, 0.005)` | `0.12` | Максимальный сдвиг радиального размытия |
| `u_inner_radius` | `mediump float` | `hint_range(0.0, 0.9, 0.02)` | `0.22` | Радиус резкой центральной зоны |
| `u_center` | `highp vec2` | — | `vec2(0.5, 0.5)` | Точка фокуса (центр экрана) |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 6 (`TEXTURE` вдоль радиального вектора)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/radial_speed_blur_2D/radial_speed_blur_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/radial_speed_blur_2D/test_radial_speed_blur_2D.tscn`
