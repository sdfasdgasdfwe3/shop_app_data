# Дизайн-система INFINITY (UI Guidelines & Standard)

Данный документ фиксирует единые правила визуального языка, типографики, скруглений, кнопок и компонентов приложения (`AppTheme` в [theme.dart](shop_app/lib/theme.dart)). Все новые и существующие экраны обязаны подчиняться данным правилам.

---

## 1. Базовые принципы (Core Pillars)

1. **Zero Emojis (Никаких смайликов в интерфейсе)**:
   - Смайлики запрещены в кнопках, навигации, вкладках, модальных окнах, бейджах и системных накладных.
   - Иконки используются строго контурные (`Icons.*_outlined` или `Icons.*_rounded`) размером 18–22px.

2. **Зеркальные стеклянные границы (Specular Glass Borders)**:
   - Карточки и поверхности используют полупрозрачный эффект матового стекла с тонкой границей `1.0–1.2px`: `AppTheme.borderLight` (`#EBFFFFFF`) в светлой теме и `AppTheme.borderDark` (`#29FFFFFF`) в тёмной, дополненной мягкой тенью в `AppTheme.cardDecoration`.

3. **Централизованные токены формы и цвета**:
   - Никаких случайных чисел и захардкоженных hex-цветов в экранах. Все радиусы берутся из `AppTheme.radius*` / `AppTheme.rounded*`, а цвета поверхностей и текста — из `AppTheme.getCardColor`, `AppTheme.getMutedSurfaceColor`, `AppTheme.getBorderColor`, `AppTheme.getTextPrimary`, `AppTheme.getTextSecondary`, а также `AppTheme.iceBackgroundDecoration` и `AppTheme.cardDecoration`.

4. **Палитра Monochrome Ice Glass (Black & White Frosted Glass)**:
   - **Primary / Accent**: Pure Obsidian `#0A0A0B` (`AppTheme.primary`), Deep Charcoal `#18181B` (`AppTheme.primaryBlue`), Zinc 800 `#27272A` (`AppTheme.primaryNavy`), Zinc 200 `#E4E4E7` (`AppTheme.accentBlue` для тёмной темы).
   - **Backgrounds**: Crisp Frosted Light `#F5F5F7` (`AppTheme.bgLight`) / Pure Obsidian Dark `#09090B` (`AppTheme.bgDark`) с градиентным фоном `AppTheme.iceBackgroundDecoration`.
   - **Cards & Muted Surfaces**: `#B8FFFFFF` (~72% матовый белый) / `#0D0A0A0B` (5% чёрного) в светлой теме и `#1CFFFFFF` (~11% матовое стекло) / `#14FFFFFF` (8% белого) в тёмной.
   - **Text**: Primary `#0A0A0B` / `#FAFAFA`, Secondary `#52525B` / `#A1A1AA`, Muted `#71717A`.
   - **Status**: `success` `#18181B`, `warning` `#52525B`, `error` `#EF4444`.

---

## 2. Токены скруглений (Shape & Radius Tokens)

| Токен | Значение | Применение |
| :--- | :--- | :--- |
| `AppTheme.radiusSm` | `10.0 px` | Бейджи, чипы статусов, мини-кнопки, превью в корзине |
| `AppTheme.radiusMd` | `14.0 px` | Поля ввода (`TextField`), кнопки (`ElevatedButton`), счётчики количества |
| `AppTheme.radiusLg` | `22.0 px` | Карточки товаров (`ItemCard`), контейнеры списков (`cardDecoration`) |
| `AppTheme.radiusXl` | `28.0 px` | Крупные модальные окна и стеклянные контейнеры |
| `AppTheme.radiusPill`| `999.0 px`| Категории каталога, овальные пиллы цены и баллов |

*(Примечание: `CardThemeData` и `DialogThemeData` в `ThemeData` используют радиус `20.0 px`, `BottomSheetThemeData` — `24.0 px` сверху).*

---

## 3. Стандарты кнопок (Button Standards)

### A. Основная кнопка (Primary Action)
- **Применение**: «В корзину», «Сохранить», «Отправить заявку».
- **Высота**: минимум `48px` (`minimumSize: Size(0, 48)`).
- **Цвет**: `AppTheme.primary` (`#0A0A0B`) с белым текстом в светлой теме; `#FFFFFF` с тёмным текстом `#0A0A0B` (или `AppTheme.gradientBox`) в тёмной.
- **Скругление**: `AppTheme.radiusMd` (`14px`).
- **Elevation**: `0` (плоская кнопка без размытой тени).

### B. Второстепенная кнопка (Secondary / Outlined Action)
- **Применение**: «Посмотреть мои накладные», «Скопировать», «Отмена».
- **Стиль**: фон карточки (`cardLight` / `cardDark`), граница `1px` (`borderLight` / `borderDark`), текст `textPrimary`.
- **Скругление**: `AppTheme.radiusMd` (`14px`).

### C. Счетчик количества (Stepper Counter)
- **Применение**: Увеличение и уменьшение количества товаров в карточке и корзине.
- **Стиль**: Компактный прямоугольник высотой 36–38px на базе `surfaceMuted` и `borderLight/Dark` с кнопками `-` и `+`.

---

## 4. Списки и текстовые блоки

- Для маркированных списков (состав, свойства) используется минималистичная точка диаметром 5px.
- Ключ-значение оформляются через полужирный шрифт ключа: `Экстракт женьшеня: тонус и иммунитет`.

---

## 5. Карточки (`ItemCard`)

- Фоновый цвет: `AppTheme.cardLight` / `AppTheme.cardDark` через `AppTheme.cardDecoration`.
- Скругление: `AppTheme.radiusLg` (`22px`).
- Фотография: Сверху со скруглением верхних углов, масштабирование `BoxFit.cover`.
- Блок цен: Цена в рублях и пилл баллов партнера (`AppTheme.roundedPill`) в одной строке.
