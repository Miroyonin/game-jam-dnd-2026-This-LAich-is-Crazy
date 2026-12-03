# SPEC: chromatic_glitch_2D

- **Тип:** Shader 2D (`canvas_item`)
- **Целевой слой / Назначение:** Хроматическая аберрация, горизонтальные glitch-разрывы и вспышка ошибки/удара для UI-сообщений, спрайтов и `SubViewportContainer` в `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[x] PROFILED`

## 1. Визуальная и математическая модель
- Шейдер работает напрямую по `TEXTURE` (без `hint_screen_texture`) и не содержит ветвлений `if/else` (при `u_intensity = 0.0` сдвиги обнуляются естественным образом).
- **Горизонтальные полосы разрыва:** экран делится на `u_band_count` строк; через `step()` и быстрый тригонометрический `hash` выбираются полосы со смещением `x_shift`.
- **Хроматическая аберрация:** 3 выборки `TEXTURE` (R, G, B) со сдвигом `±u_aberration * u_intensity`.
- **Вспышка ошибки:** активные полосы разрыва дополнительно подкрашиваются в `u_flash_color`.

## 2. Входные параметры (API)
### Uniforms (`chromatic_glitch_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_intensity` | `mediump float` | `hint_range(0.0, 1.0, 0.01)` | `0.5` | Общая сила эффекта (`0.0` — оригинал) |
| `u_aberration` | `mediump float` | `hint_range(0.0, 0.08, 0.001)` | `0.018` | Максимальный сдвиг R/B каналов |
| `u_tear_strength` | `mediump float` | `hint_range(0.0, 0.25, 0.005)` | `0.08` | Амплитуда горизонтального разрыва строк |
| `u_band_count` | `mediump float` | `hint_range(4.0, 128.0, 1.0)` | `28.0` | Количество горизонтальных полос |
| `u_band_density` | `lowp float` | `hint_range(0.0, 1.0, 0.02)` | `0.35` | Доля срабатывающих полос разрыва |
| `u_glitch_speed` | `mediump float` | `hint_range(0.0, 40.0, 0.5)` | `18.0` | Частота обновления глитча |
| `u_flash_color` | `lowp vec4` | `source_color` | `vec4(1.0, 0.15, 0.25, 0.45)` | Цвет вспышки на полосах сбоя |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 3 (`TEXTURE` для R, G, B)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют (`step`, `clamp`, `mix`)

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/chromatic_glitch_2D/chromatic_glitch_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/chromatic_glitch_2D/test_chromatic_glitch_2D.tscn`
