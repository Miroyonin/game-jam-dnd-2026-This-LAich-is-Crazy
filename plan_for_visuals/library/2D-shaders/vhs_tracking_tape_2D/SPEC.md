# SPEC: vhs_tracking_tape_2D

- **Тип:** Shader 2D (`canvas_item`, для `SubViewportContainer` / `TextureRect`)
- **Целевой слой / Назначение:** Эффект старой VHS-кассеты и ЭЛТ-телевизора: бегущая вверх/вниз с периодичностью полоса трекинга (горизонтальный сдвиг пикселей по линии), джиттер строк, шум ленты и chroma bleed без `hint_screen_texture` для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- Работает напрямую по `TEXTURE` вьюпорта (без копирования экрана).
- **В `fragment()`:**
  - **Полоса трекинга (`bar_mask`):** вычисляется циклическая позиция `roll_pos = fract(TIME * u_roll_speed)` (знак скорости задаёт движение вверх или вниз) и обёрнутое расстояние `min(abs(v_uv.y - roll_pos), 1.0 - abs(v_uv.y - roll_pos))`.
  - Внутри полосы строки смещаются волной и строковым шумом по X, а также добавляется аналоговый «снег».
  - **Chroma Bleed:** 3 выборки `TEXTURE` (R, G, B) со сдвигом `u_chroma_bleed`.

## 2. Входные параметры (API)
### Uniforms (`vhs_tracking_tape_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_roll_speed` | `mediump float` | `hint_range(-1.5, 1.5, 0.05)` | `0.25` | Скорость и направление полосы трекинга (`>0` вниз, `<0` вверх) |
| `u_bar_height` | `mediump float` | `hint_range(0.02, 0.4, 0.01)` | `0.12` | Высота полосы искажения (доля экрана) |
| `u_bar_shift` | `mediump float` | `hint_range(0.0, 0.15, 0.005)` | `0.035` | Горизонтальный сдвиг пикселей внутри полосы |
| `u_row_jitter` | `mediump float` | `hint_range(0.0, 0.02, 0.001)` | `0.002` | Мелкий дрожащий сдвиг строк по всему экрану |
| `u_chroma_bleed` | `mediump float` | `hint_range(0.0, 0.02, 0.0005)` | `0.004` | Сдвиг R/B каналов |
| `u_tape_noise` | `lowp float` | `hint_range(0.0, 0.5, 0.02)` | `0.18` | Интенсивность шума ленты в полосе трекинга |
| `u_intensity` | `lowp float` | `hint_range(0.0, 1.0, 0.02)` | `1.0` | Общая сила эффекта |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 3 (`TEXTURE` для R, G, B)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/vhs_tracking_tape_2D/vhs_tracking_tape_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/vhs_tracking_tape_2D/test_vhs_tracking_tape_2D.tscn`
