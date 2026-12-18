# MacRadio

**A minimalist radio player for macOS that lives right in the Menu Bar.**

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT"></a>
  <a href="https://github.com/andfriden/MacRadio/releases/latest"><img src="https://img.shields.io/github/v/release/andfriden/MacRadio?label=latest%20release" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/platform-macOS-blue.svg" alt="Platform: macOS">
</p>

**🇬🇧 English** · [🇷🇺 Русский](#russian)

**Latest release:** [MacRadio v1.1](https://github.com/andfriden/MacRadio/releases/tag/v1.1) · [Download DMG](https://github.com/andfriden/MacRadio/releases/download/v1.1/MacRadio-v1.1.dmg)

<p align="center">
  <img src="screenshots/macradio-compact.png" width="346" alt="MacRadio menu bar player in Compact layout">
</p>

---

<a id="english"></a>

## 🇬🇧 English

MacRadio is a native radio player for macOS, designed to let you listen to internet radio without keeping a large player window open.

The main interaction happens through a compact Menu Bar Player with quick access to playback, volume, track information, and stations.

### Features

* Native macOS Menu Bar Player
* Play / Pause and Previous / Next station controls
* Volume and Mute controls
* Classic and Compact player layouts with full-width controls and volume slider
* Station library with search, favorites, and recent stations
* User-added radio stations: add, edit, and delete
* Optional station artwork and automatic track artwork lookup
* ICY Metadata support
* Automatic recovery after sleep, wake, and temporary stream interruptions
* Track-change notifications, media keys, and Now Playing integration
* Minimal macOS-native interface
* Universal macOS build

### What's New in 1.1

* Fixed Menu Bar popover clipping: the window now sizes automatically to fit its content and stays fully on screen, keeping the header and Back button accessible.
* Settings and the station editor now open inside the popover; the Settings header and section tabs hide while adding or editing a station.
* Improved user station handling: required-field validation, disabled Add/Save while Name or Stream URL is empty or invalid, editing and deleting stations, cleanup of conflicting saved entries, backup of corrupted data, and thread-safe storage.
* Updated Classic and Compact layouts: playback controls and the volume slider fill the full width, with the central Play/Pause button highlighted by an accent.
* Added station search, favorites, and recent stations with edge-case handling.
* Improved ICY metadata parsing, malformed metadata handling, artwork lookup, and playback recovery after sleep/wake and network interruptions.
* Added a unit test suite, updated the README (English section first, Russian second), and added an app screenshot.
* Universal build: `x86_64 + arm64`, version `1.1` (build `2`).

### ICY Metadata

MacRadio supports ICY Metadata from compatible radio streams.

When available, the player can display:

* Artist
* Track title
* Stream information

Metadata availability and accuracy depend on the radio station and its streaming server.

Not every station provides ICY Metadata. Some streams provide incomplete information or update metadata incorrectly. In these cases, MacRadio continues playback normally, but artist or track information may be missing or inaccurate.

### User Stations

MacRadio allows you to add, edit, and delete your own radio stations.

Required fields:

* Station name
* Stream URL

The action button stays disabled while the station name or stream URL is empty or invalid. Genre, description, website URL, and logo URL are optional.

This makes it possible to use radio streams that are not included in the built-in MacRadio station library.

### Requirements

* macOS 26.5 or later
* Xcode 26.5 or later for development
* Swift / SwiftUI
* AVFoundation

### Installation

1. Download [MacRadio-v1.1.dmg](https://github.com/andfriden/MacRadio/releases/download/v1.1/MacRadio-v1.1.dmg) from the [latest release](https://github.com/andfriden/MacRadio/releases/tag/v1.1).
2. Open the DMG and drag **MacRadio.app** to the **Applications** folder.
3. Launch MacRadio from Applications or Launchpad — the app runs as a Menu Bar icon and does not appear in the Dock.
4. If macOS warns that the app is from an unidentified developer, open **System Settings → Privacy & Security** and click **Open Anyway**, then confirm the launch.
5. Click the MacRadio icon in the Menu Bar to open the player. You can change the Classic/Compact layout and other options in **Settings**.

### Building from Source

Clone the repository:

```bash
git clone https://github.com/andfriden/MacRadio.git
cd MacRadio
```

Open the project in Xcode:

```bash
open MacRadio.xcodeproj
```

Select the **MacRadio** scheme and build the project.

### Running Tests

Run the unit test suite with:

```bash
xcodebuild -project MacRadio.xcodeproj -scheme MacRadio -destination 'platform=macOS' test
```

### Project Structure

The project is built with SwiftUI and AVFoundation and follows a modular structure:

* `App` — application lifecycle, shared state, and menu bar entry point
* `Audio` — radio playback, volume, and connection recovery
* `Media` — media keys, Now Playing, and notifications
* `Metadata` — ICY metadata parsing and artwork resolution
* `Models` — radio stations, tracks, and player state
* `Settings` — application settings and station editor UI
* `Stations` — station loading, validation, storage, and management
* `Views` — menu bar popover, station lists, and player controls
* `Resources` — bundled station catalog
* `MacRadioTests` — unit tests

### Current Limitations

* ICY Metadata is not available from every radio stream.
* Some stations provide incomplete or inaccurate metadata.
* Station logos and artwork depend on available data sources.
* User stations require a valid HTTP or HTTPS stream URL.
* Some streams may behave differently depending on their server or network conditions.

### Roadmap

MacRadio is actively developed.

Planned improvements include:

* Further improvements to station management and import/export
* Enhanced metadata and artwork matching
* Keyboard shortcuts and accessibility refinements
* Additional player and playback improvements

### Support the Project

If you would like to support MacRadio development, you can use the QR code below.

<p align="center">
  <img src="screenshots/macradio-support-qr.png" width="180" alt="Support MacRadio QR code">
</p>

### License

MacRadio is open-source software released under the [MIT License](LICENSE).

Copyright © 2026 Anders Friden.

---

<a id="russian"></a>

## 🇷🇺 Русский

MacRadio — нативный радиоплеер для macOS, созданный для прослушивания интернет-радио без отдельного большого окна.

Основное взаимодействие происходит через компактный Menu Bar Player с быстрым доступом к воспроизведению, громкости, информации о треке и радиостанциям.

**Последний релиз:** [MacRadio v1.1](https://github.com/andfriden/MacRadio/releases/tag/v1.1) · [Скачать DMG](https://github.com/andfriden/MacRadio/releases/download/v1.1/MacRadio-v1.1.dmg)

### Возможности

* Нативный Menu Bar Player для macOS
* Play / Pause и переключение предыдущей / следующей станции
* Управление громкостью и Mute
* Раскладки Classic и Compact с контролами и ползунком громкости на всю ширину
* Библиотека радиостанций с поиском, избранным и недавними станциями
* Пользовательские радиостанции: добавление, редактирование и удаление
* Необязательный логотип станции и автоматический подбор artwork трека
* Поддержка ICY Metadata
* Автоматическое восстановление после сна, пробуждения и временных проблем с потоком
* Уведомления о смене трека, поддержка media keys и Now Playing
* Минималистичный интерфейс в стиле macOS
* Универсальная сборка для macOS

### Что нового в 1.1

* Исправлено обрезание поповера Menu Bar: окно автоматически подстраивается под содержимое и полностью помещается на экране, кнопка «Назад» и шапка всегда доступны.
* Настройки и редактор станций теперь открываются внутри поповера; во время добавления и редактирования станции заголовок «Settings» и вкладки разделов скрываются.
* Улучшена работа с пользовательскими станциями: валидация обязательных полей, блокировка сохранения при пустых Name/Stream URL, редактирование и удаление станций, очистка конфликтующих записей, резервная копия повреждённых данных и потокобезопасное хранилище.
* Обновлены раскладки Classic и Compact: кнопки управления и ползунок громкости занимают всю ширину блока, центральная кнопка Play/Pause выделена акцентом.
* Добавлены поиск по станциям, избранное и недавние станции с корректной обработкой граничных состояний.
* Улучшены разбор ICY Metadata, обработка некорректных метаданных, поиск artwork и восстановление воспроизведения после сна/пробуждения и сетевых сбоев.
* Добавлен набор юнит-тестов, обновлён README (английский раздел первым, русский вторым) и добавлен скриншот приложения.
* Сборка универсальная: `x86_64 + arm64`, версия `1.1` (build `2`).

### ICY Metadata

MacRadio поддерживает ICY Metadata для совместимых радиопотоков.

Когда поток предоставляет корректные метаданные, плеер может отображать:

* исполнителя;
* название трека;
* информацию о потоке.

Доступность и корректность метаданных зависят от радиостанции и её streaming-сервера.

Не все станции предоставляют ICY Metadata. Некоторые потоки передают неполные данные или обновляют их некорректно. В таких случаях MacRadio продолжает воспроизведение, но информация об исполнителе или текущем треке может отсутствовать или отображаться некорректно.

### Пользовательские станции

MacRadio позволяет добавлять, редактировать и удалять собственные радиостанции.

Обязательные поля:

* Название станции
* URL потока

Кнопка добавления или сохранения неактивна, пока название станции или URL потока пустые или некорректные. Жанр, описание, сайт и логотип станции являются необязательными.

Это позволяет использовать радиопотоки, которых нет во встроенной библиотеке MacRadio.

### Требования

* macOS 26.5 или новее
* Xcode 26.5 или новее для разработки
* Swift / SwiftUI
* AVFoundation

### Установка

1. Скачайте [MacRadio-v1.1.dmg](https://github.com/andfriden/MacRadio/releases/download/v1.1/MacRadio-v1.1.dmg) из [последнего релиза](https://github.com/andfriden/MacRadio/releases/tag/v1.1).
2. Откройте DMG и перетащите **MacRadio.app** в папку **Applications**.
3. Запустите MacRadio из Applications или Launchpad — приложение работает как значок в строке меню (Menu Bar) и не отображается в Dock.
4. Если macOS предупредит, что приложение от неизвестного разработчика, откройте **System Settings → Privacy & Security** и нажмите **Open Anyway**, затем подтвердите запуск.
5. Нажмите на значок MacRadio в строке меню, чтобы открыть плеер. Раскладку Classic/Compact и остальные параметры можно изменить в разделе **Settings**.

### Сборка из исходного кода

Клонируйте репозиторий:

```bash
git clone https://github.com/andfriden/MacRadio.git
cd MacRadio
```

Откройте проект в Xcode:

```bash
open MacRadio.xcodeproj
```

Выберите схему **MacRadio** и соберите проект.

### Запуск тестов

Запустите набор юнит-тестов командой:

```bash
xcodebuild -project MacRadio.xcodeproj -scheme MacRadio -destination 'platform=macOS' test
```

### Структура проекта

Проект построен на SwiftUI и AVFoundation и разделён на несколько основных компонентов:

* `App` — жизненный цикл приложения, общее состояние и точка входа Menu Bar
* `Audio` — воспроизведение радио, громкость и восстановление соединения
* `Media` — media keys, Now Playing и уведомления
* `Metadata` — разбор ICY Metadata и подбор artwork
* `Models` — радиостанции, треки и состояние плеера
* `Settings` — настройки приложения и интерфейс редактора станций
* `Stations` — загрузка, валидация, хранение и управление станциями
* `Views` — поповер Menu Bar, списки станций и элементы управления плеером
* `Resources` — встроенный каталог радиостанций
* `MacRadioTests` — юнит-тесты

### Текущие ограничения

* ICY Metadata доступен не для всех радиопотоков.
* Некоторые станции передают неполные или некорректные метаданные.
* Доступность логотипов и artwork зависит от источника данных.
* Пользовательские станции требуют корректный HTTP или HTTPS URL потока.
* Поведение некоторых потоков может зависеть от сервера радиостанции и сетевых условий.

### Roadmap

MacRadio активно развивается.

Планируемые улучшения:

* дальнейшее улучшение управления станциями и импорт/экспорт;
* улучшение сопоставления metadata и artwork;
* горячие клавиши и улучшения доступности;
* дальнейшие улучшения плеера и восстановления воспроизведения.

### Поддержка проекта

Если вы хотите поддержать развитие MacRadio, можете воспользоваться QR-кодом ниже.

<p align="center">
  <img src="screenshots/macradio-support-qr.png" width="180" alt="QR-код для поддержки MacRadio">
</p>

### Лицензия

MacRadio распространяется как открытое ПО по [лицензии MIT](LICENSE).

Copyright © 2026 Anders Friden.

---

**[🇬🇧 English](#english)**
