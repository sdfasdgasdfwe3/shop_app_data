# Дизайн-система INFINITY (UI Guidelines & Standard)

Данный документ фиксирует единые правила визуального языка, типографики, скруглений, кнопок и компонентов приложения (`AppTheme` в [theme.dart](shop_app/lib/theme.dart)). Все новые и существующие экраны обязаны подчиняться данным правилам.

---

## 1. Базовые принципы (Core Pillars)

1. **Zero Emojis (Никаких смайликов в интерфейсе)**:
   - Смайлики запрещены в кнопках, навигации, вкладках, модальных окнах, бейджах и системных накладных.
   - Иконки используются строго контурные (`Icons.*_outlined` или `Icons.*_rounded`) размером 18–20px.

2. **Hairline-границы (1px Border)**:
   - Вместо тяжёлых теней используется тонкая 1px граница `AppTheme.borderLight` (`#E8E5DD`) в светлой теме и `AppTheme.borderDark` (`#2E2A27`) в тёмной.

3. **Централизованные токены формы и цвета**:
   - Никаких случайных чисел и захардкоженных hex-цветов в экранах. Все радиусы берутся из `AppTheme.radius*` / `AppTheme.rounded*`, а цвета поверхностей и текста — из `AppTheme.getCardColor`, `AppTheme.getMutedSurfaceColor`, `AppTheme.getBorderColor`, `AppTheme.getTextPrimary`, `AppTheme.getTextSecondary`.

4. **Палитра Soft Lifestyle (Warm Stone & Forest Sage)**:
   - **Primary**: Warm Stone 900 `#1C1917` (светлая) / `#FFFFFF` (тёмная) для основных кнопок и заголовков.
   - **Secondary Accent**: Deep Forest Sage `#2D6A4F` (светлая) / Soft Sage Green `#52B788` (тёмная) для акцентов, ссылок и активных фильтров.
   - **Backgrounds**: Warm Linen `#FBFBF9` (светлая) / Deep Warm Charcoal `#121212` (тёмная).
   - **Cards & Muted Surfaces**: `#FFFFFF` / `#F4F2EC` (светлая) и `#1C1917` / `#292524` (тёмная).
   - **Status**: `success` `#10B981`, `warning` `#F59E0B`, `error` `#EF4444`.

---

## 2. Токены скруглений (Shape & Radius Tokens)

| Токен | Значение | Применение |
| :--- | :--- | :--- |
| `AppTheme.radiusSm` | `10.0 px` | Бейджи, чипы статусов, мини-кнопки, превью в корзине |
| `AppTheme.radiusMd` | `14.0 px` | Поля ввода (`TextField`), кнопки (`ElevatedButton`), счётчики количества |
| `AppTheme.radiusLg` | `20.0 px` | Карточки товаров (`ItemCard`), контейнеры списков, диалоги |
| `AppTheme.radiusXl` | `28.0 px` | `BottomSheet` (шторки снизу), крупные модальные окна |
| `AppTheme.radiusPill`| `999.0 px`| Категории каталога, овальные пиллы цены и баллов |

Изменение значений в `AppTheme` автоматически меняет внешний вид всех экранов одновременно.

---

## 3. Стандарты кнопок (Button Standards)

### A. Основная кнопка (Primary Action)
- **Применение**: «В корзину», «Сохранить», «Отправить заявку».
- **Высота**: 44–48px.
- **Цвет**: `AppTheme.primary` (`#1C1917`) в светлой теме, `#FFFFFF` / `AppTheme.primaryBlue` в тёмной.
- **Скругление**: `AppTheme.radiusMd (14px)`.
- **Elevation**: 0 (плоская кнопка без размытой тени).

### B. Второстепенная кнопка (Secondary / Outlined Action)
- **Применение**: «Посмотреть мои накладные», «Скопировать», «Отмена».
- **Стиль**: фон карточки, 1px hairline граница (`borderLight` / `borderDark`), текст `textPrimary`.
- **Скругление**: `AppTheme.radiusMd (14px)`.

### C. Счетчик количества (Stepper Counter)
- **Применение**: Увеличение и уменьшение количества товаров в карточке и корзине.
- **Стиль**: Компактный прямоугольник высотой 36–38px на базе `surfaceMuted` и `borderLight/Dark` с кнопками `-` и `+`.

---

## 4. Списки и текстовые блоки

- Для маркированных списков (состав, свойства) используется минималистичная точка диаметром 5px.
- Ключ-значение оформляются через полужирный шрифт ключа: `Экстракт женьшеня: тонус и иммунитет`.

---

## 5. Карточки (`ItemCard`)

- Фоновый цвет: `AppTheme.cardLight` (`#FFFFFF`) / `AppTheme.cardDark` (`#1C1917`).
- Скругление: `AppTheme.radiusLg (20px)`.
- Фотография: Сверху со скруглением верхних углов, масштабирование `BoxFit.cover`.
- Блок цен: Пиллы цены в рублях и баллов партнера (`AppTheme.roundedPill`).
