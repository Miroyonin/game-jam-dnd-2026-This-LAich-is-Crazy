# SPEC: `cb_pixelate_crt` (Пост-процесс пикселизации и мягкого CRT)

- **Тип:** `Shader 2D` (экранный пост-эффект)
- **Целевой слой / Назначение:** Пикселизация 3D-рендера арены и лёгкий контролируемый CRT-эффект на слое `PixelPostProcess` (`layer = 0`) строго под интерфейсом `MinimalHud` (`layer = 1`).
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- **Кривизна экрана:** радиальное искажение `warped = centered * (1.0 + dot(centered, centered) * u_curvature * u_crt_strength)` с отсечением границ через `step()`.
- **Пикселизация:** квантование `SCREEN_UV` по шагу `SCREEN_PIXEL_SIZE * u_pixel_size` с плавным переключателем `mix(safe_uv, pix_uv, u_enabled)`.
- **Хроматическая аберрация, сканлайны и виньетка:** 3 выборки `hint_screen_texture, filter_nearest` (R/G/B со сдвигом `u_aberration * u_crt_strength`), синусоидальные сканлайны, привязанные к строкам виртуальных пикселей, и мягкая виньетка по краям.

## 2. Входные параметры (API)
### Uniforms (`cb_pixelate_crt.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_pixel_size` | `float` | `hint_range(1.0, 16.0, 1.0)` | `2.0` | Размер виртуального пикселя в экранных пикселях |
| `u_enabled` | `float` | `hint_range(0.0, 1.0, 1.0)` | `1.0` | Включение пикселизации (`0.0` / `1.0`) |
| `u_crt_strength` | `float` | `hint_range(0.0, 1.0, 0.05)` | `0.35` | Общая сила CRT-эффекта (`0.0` — выкл) |
| `u_curvature` | `float` | `hint_range(0.0, 0.25, 0.005)` | `0.03` | Кривизна CRT-стекла |
| `u_aberration` | `float` | `hint_range(0.0, 0.008, 0.0002)` | `0.0008` | Сдвиг R/B каналов |
| `u_scanline_strength` | `float` | `hint_range(0.0, 0.6, 0.02)` | `0.14` | Контраст сканлайнов |
| `u_vignette` | `float` | `hint_range(0.0, 0.8, 0.02)` | `0.20` | Затемнение по краям |

## 3. Бюджет производительности (`gl_compatibility`)
- **Текстурных выборок в `fragment()`:** 3 (`hint_screen_texture` для R, G, B).
- **Использование `hint_screen_texture` / `hint_depth_texture`:** 1 копирование `hint_screen_texture` на весь экран (без `hint_depth_texture`).
- **Использование `discard`:** Нет (`unshaded`).

## 4. Файлы модуля
- Шейдер: `contract_branch/shaders/cb_pixelate_crt.gdshader`
- Сцена: `contract_branch/contract_main.tscn` (`PixelPostProcess/PixelateRect`)
