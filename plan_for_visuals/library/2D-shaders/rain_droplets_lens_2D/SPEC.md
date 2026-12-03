# SPEC: rain_droplets_lens_2D

- **Тип:** Shader 2D (`canvas_item`, для `SubViewportContainer` / `TextureRect`)
- **Целевой слой / Назначение:** Капли воды на линзе камеры (дождь, близость к водопаду): процедурные стекающие капли с преломлением фона, влажным следом и лёгким бликом без дополнительных текстур и `hint_screen_texture` для `gl_compatibility` / WebGL 2.0
- **Статус:** `[x] SPEC` | `[x] CODE` | `[x] SCENE` | `[ ] PROFILED`

## 1. Визуальная и математическая модель
- Читает `TEXTURE` из `SubViewportContainer` (**всего 1 выборка** текстуры экрана, без текстур шума и без `hint_screen_texture`).
- **В `fragment()`:**
  - Экран разбивается на 2 слоя ячеек (крупные стекающие капли + мелкие статичные капли тумана).
  - Для каждой ячейки вычисляется локальный вектор от центра капли, формирующий маску капли, влажный след за ней и вектор преломления `refract_offset`.
  - Финальная выборка `TEXTURE` смещается на `refract_offset` (перевёрнутое преломление внутри капли) и слегка подсвечивается по кромке.

## 2. Входные параметры (API)
### Uniforms (`rain_droplets_lens_2D.gdshader`)
| Имя | Тип | Диапазон / Hint | По умолчанию | Описание |
| :--- | :--- | :--- | :--- | :--- |
| `u_intensity` | `lowp float` | `hint_range(0.0, 1.0, 0.02)` | `1.0` | Общая видимость капель (`0.0` — сухое стекло) |
| `u_drop_scale` | `mediump float` | `hint_range(4.0, 28.0, 1.0)` | `10.0` | Плотность сетки капель |
| `u_fall_speed` | `mediump float` | `hint_range(0.0, 4.0, 0.05)` | `0.85` | Скорость стекания капель вниз |
| `u_refraction` | `mediump float` | `hint_range(0.0, 0.15, 0.005)` | `0.055` | Сила преломления фона внутри капель |
| `u_highlight` | `lowp float` | `hint_range(0.0, 0.6, 0.02)` | `0.18` | Яркость блика на каплях |

## 3. Бюджет производительности (Compatibility)
- **Текстурных выборок в `fragment()`:** 1 (`TEXTURE`)
- **Использование `hint_screen_texture` / `hint_depth_texture`:** Нет
- **Использование `discard`:** Нет
- **Ветвления в `fragment()`:** Отсутствуют

## 4. Файлы модуля и тестовая сцена
- Шейдер: `library/2D-shaders/rain_droplets_lens_2D/rain_droplets_lens_2D.gdshader`
- Тестовая сцена: `test-project/shaders-library/test_scenes/2D-shaders/rain_droplets_lens_2D/test_rain_droplets_lens_2D.tscn`
