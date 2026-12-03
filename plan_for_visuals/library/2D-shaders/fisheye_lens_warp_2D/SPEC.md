# SPEC: fisheye_lens_warp_2D

- **Тип:** Shader 2D (`canvas_item`, для `SubViewportContainer` / `TextureRect`)
- **Целевой слой / Назначение:** Изогнутый формат обзора камеры (Fisheye / Barrel / Pincushion), краевая хроматическая аберрация и виньетка без `hint_screen_texture` для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- Применяется к `SubViewportContainer` (читает `TEXTURE` вьюпорта без копирования фреймбуфера).
- **В `fragment()`:**
  - Центрированные координаты `p = v_uv * 2.0 - 1.0`, квадрат радиуса `r2 = dot(p, p)`.
  - Искажение линзы: `warped = p * (1.0 + u_distortion * r2) * u_zoom` (`u_distortion > 0` — выпуклый Fisheye/Barrel, `< 0` — вогнутый Pincushion).
  - Выход за границы `[0, 1]` маскируется через `step()` без `discard` и `if/else`.
  - Краевая хроматическая аберрация `u_aberration * r2` выполняется 3 выборками (R, G, B).

## 2. Входные параметры (API)
### Uniforms (`fisheye_lens_warp_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_distortion` | `mediump float` | `hint_range(-0.6, 1.0, 0.01)` | `0.38` | Сила кривизны (`>0` Fisheye, `<0` Pincushion) |
| `u_zoom` | `mediump float` | `hint_range(0.4, 1.6, 0.01)` | `0.82` | Масштаб кадра для компенсации обрезки краёв |
| `u_aberration` | `mediump float` | `hint_range(0.0, 0.03, 0.001)` | `0.006` | Краевой сдвиг R/B каналов |
| `u_vignette` | `lowp float` | `hint_range(0.0, 1.5, 0.02)` | `0.45` | Затемнение по краям линзы |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 3 (`TEXTURE` для R, G, B)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/fisheye_lens_warp_2D/fisheye_lens_warp_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/fisheye_lens_warp_2D/test_fisheye_lens_warp_2D.tscn`
