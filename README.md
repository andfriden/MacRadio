# MacRadio

**A minimalist radio player for macOS that lives right in the Menu Bar.**

**🇬🇧 English** · [🇷🇺 Русский](#russian)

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

### Key Improvements

* The Menu Bar popover sizes itself to fit its content and stays on screen
* Settings and station editing open inside the popover without a separate window
* Station editor validates required fields and can detect ICY station information
* Saved stations are validated on load; corrupted data is backed up and conflicting entries are cleaned up
* Metadata parsing, playback recovery, artwork lookup, settings, and station storage are covered by unit tests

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

* macOS
* Xcode 26.5 or later for development
* Swift / SwiftUI
* AVFoundation

### Installation

Download the latest MacRadio release and open the DMG.

Drag **MacRadio** to the Applications folder.

MacRadio runs as a Menu Bar application and does not appear as a regular application in the Dock.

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

### License

This project is currently under development.

License information will be added before the first public release.

---

<a id="russian"></a>

## 🇷🇺 Русский

MacRadio — нативный радиоплеер для macOS, созданный для прослушивания интернет-радио без отдельного большого окна.

Основное взаимодействие происходит через компактный Menu Bar Player с быстрым доступом к воспроизведению, громкости, информации о треке и радиостанциям.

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

### Ключевые улучшения

* Поповер Menu Bar автоматически подстраивает размер под содержимое и остаётся в пределах экрана
* Настройки и редактор станций открываются внутри поповера, без отдельного окна
* Редактор станции проверяет обязательные поля и умеет определять параметры станции по ICY
* Сохранённые станции проверяются при загрузке; повреждённые данные сохраняются в резервную копию, конфликтующие записи очищаются
* Разбор метаданных, восстановление воспроизведения, поиск artwork, настройки и хранилище станций покрыты юнит-тестами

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

* macOS
* Xcode 26.5 или новее для разработки
* Swift / SwiftUI
* AVFoundation

### Установка

Скачайте последнюю версию MacRadio и откройте DMG.

Перетащите **MacRadio** в папку Applications.

MacRadio работает как Menu Bar приложение и не отображается как обычное приложение в Dock.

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

### Лицензия

Проект находится в активной разработке.

Информация о лицензии будет добавлена перед первым публичным релизом.

---

**[🇬🇧 English](#english)**
