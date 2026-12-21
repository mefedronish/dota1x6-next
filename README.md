# Dota 1x6 Next (RU)

Модульный скрипт-пак с высоким FPS для кастомки **Dota 1x6** на **Umbrella (Dota 2)**. Полная поддержка **русского и английского** интерфейса.

## Установка (из Releases)

1. Скачайте файл `dota1x6_next.lua` из последнего релиза:
   https://github.com/mefedronish/dota1x6-next/releases/latest
2. Скопируйте `dota1x6_next.lua` в папку `scripts` внутри директории Umbrella (обычно `%APPDATA%\<папка Umbrella>\scripts\dota1x6_next.lua`).
3. Запустите Dota 2 через Umbrella (если игра уже открыта, нажмите `F7` для перезагрузки скриптов).

## Где открыть меню

- `Scripts -> 1x6 Next` — общие модули (`Core`, `Heroes`, `Items`, `Overlay`, `Dodger`, `Chain Control`, `Utility`, `FoW Radar`, `Meta Advisor`, `Universal Combo`).
- `Heroes -> Hero List -> <Hero> -> 1x6 Next` — настройки комбо и способностей конкретного героя.

## Основные возможности

- **55/55 героев Dota 1x6** — единый комбо-движок + `Universal Combo`, умное микро иллюзий/саммонов и автофарм леса для `Tempest Double`, `Treants` и `Eidolons` с компактным мини-HUD.
- **`Dodger` и `Chain Control`** — уворот и диспел под механики и таланты 1x6 с обновлённым окном настройки скиллов (`Match / All / STR / AGI / INT / UNI / Items`) и цепочка контроля со сбиванием `Linken's Sphere` / `Mirror Shield`.
- **`Overlay` и `FoW Radar`** — КД способностей/предметов врагов и вражеского глифа, `Lethal HUD` (`Axe`, `Anti-Mage`, `Zeus`, `Lina`, `Sniper`, `Alchemist`, `Terrorblade`) и безопасные уведомления по глобальным частицам (сферы, телепорты, клив в лесу, варды).
- **`Meta Advisor`** — подсказки по пикам, сборкам и контр-предметам с быстрой покупкой.
- **Автоматизация** — `Auto Armlet` / `Sabatons of Mordiggian`, `Auto Power Treads` / `Adaptive Boots`, `Auto Bottle` / `Phase Boots`, выход из `Sprout`, `Auto Hand of Midas` / `Dust of Appearance`, авто-пик на драфте и `Purple Sphere Sniper Reroll`.
- **Автообновление** — встроенные кнопки во вкладке `Core` для обновления самого скрипта (из GitHub Releases) и ежедневной базы `Meta Advisor`.

> **Важно:** `Dodger` давно не проверялся в живых матчах — если попадётся пропуск доджа или баг, создайте Issue с фрагментом `debug.log`, героем и скиллом.

------

# Dota 1x6 Next (EN)

Modular, high-FPS script pack for **Dota 1x6** on **Umbrella (Dota 2)** with full **English & Russian** UI support.

## Installation (from Releases)

1. Download `dota1x6_next.lua` from the latest release:
   https://github.com/mefedronish/dota1x6-next/releases/latest
2. Copy `dota1x6_next.lua` into the `scripts` folder inside your Umbrella directory (typically `%APPDATA%\<Umbrella folder>\scripts\dota1x6_next.lua`).
3. Launch Dota 2 via Umbrella (if the game is already running, press `F7` to reload scripts).

## Menu Locations

- `Scripts -> 1x6 Next` — shared modules (`Core`, `Heroes`, `Items`, `Overlay`, `Dodger`, `Chain Control`, `Utility`, `FoW Radar`, `Meta Advisor`, `Universal Combo`).
- `Heroes -> Hero List -> <Hero> -> 1x6 Next` — per-hero combo and ability settings.

## Key Features

- **55/55 Dota 1x6 heroes** — shared combo engine + `Universal Combo`, smart summon/illusion micro, and `Tempest Double` / `Treants` / `Eidolons` jungle auto-farm with a compact mini-HUD.
- **Dodger & Chain Control** — 1x6-aware dodger/dispel with a redesigned interactive spell matrix (`Match / All / STR / AGI / INT / UNI / Items`) and CC chaining with `Linken's Sphere` / `Mirror Shield` breaking.
- **Overlay & FoW Radar** — enemy ability/item CDs, enemy glyph CD panel, `Lethal HUD` (`Axe`, `Anti-Mage`, `Zeus`, `Lina`, `Sniper`, `Alchemist`, `Terrorblade`), and safe global-particle FoW alerts (orb drops, teleports, jungle cleave, wards).
- **Meta Advisor** — pick recommendations, item builds, and counter items with one-click quick-buy.
- **Automation** — `Auto Armlet` / `Sabatons of Mordiggian`, `Auto Power Treads` / `Adaptive Boots`, `Auto Bottle` / `Phase Boots`, `Sprout` escape, `Auto Hand of Midas` / `Dust of Appearance`, Draft Auto-Pick, and `Purple Sphere Sniper Reroll`.
- **Auto-Updates** — built-in buttons in `Core` to update both the script (from GitHub Releases) and the daily `Meta Advisor` database.

> **Known note:** Dodger has not been live-tested in recent builds; if you hit a missed dodge or bug, please open an issue with your `debug.log` snippet and hero/spell details.
