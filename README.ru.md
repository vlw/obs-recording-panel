<div align="center">

[![Read in English](https://img.shields.io/badge/🇬🇧_Read_in_English-README.md-2563eb?style=for-the-badge)](./README.md)

# OBS Recording Panel

**Минималистичный виджет для панели KDE Plasma 6 с контролем записи и микрофона OBS Studio напрямую через OBS WebSocket 5.**

[![Release](https://img.shields.io/github/v/release/vlw/obs-recording-panel?style=for-the-badge&logo=github&color=2ea043)](https://github.com/vlw/obs-recording-panel/releases/latest)
[![Build](https://img.shields.io/github/actions/workflow/status/vlw/obs-recording-panel/release.yml?style=for-the-badge&label=Build&logo=githubactions&logoColor=white)](https://github.com/vlw/obs-recording-panel/actions/workflows/release.yml)
[![KDE Plasma](https://img.shields.io/badge/KDE_Plasma-6.6%2B_(6.8.3)-1d99f3?style=for-the-badge&logo=kdeplasma&logoColor=white)](#-совместимость)
[![KDE neon](https://img.shields.io/badge/Проверено_на-KDE_neon_24.04-008080?style=for-the-badge&logo=kde&logoColor=white)](#-совместимость)
[![OBS WebSocket](https://img.shields.io/badge/OBS_WebSocket-v5-302e31?style=for-the-badge&logo=obsstudio&logoColor=white)](https://github.com/obsproject/obs-websocket)

[![Views](https://hits.sh/github.com/vlw/obs-recording-panel.svg?style=for-the-badge&label=Views&color=0e75b6)](https://hits.sh/github.com/vlw/obs-recording-panel/)
[![Downloads](https://img.shields.io/github/downloads/vlw/obs-recording-panel/total?style=for-the-badge&color=6e40c9)](https://github.com/vlw/obs-recording-panel/releases)
[![Stars](https://img.shields.io/github/stars/vlw/obs-recording-panel?style=for-the-badge&color=f59e0b)](https://github.com/vlw/obs-recording-panel/stargazers)
[![License](https://img.shields.io/github/license/vlw/obs-recording-panel?style=for-the-badge&color=64748b)](./LICENSE)

<br/>

<img src="./assets/preview.png" alt="OBS Recording Panel на панели KDE Plasma 6 с всплывающей подсказкой" width="100%" />

</div>

---

## 🖼️ Состояния и темы

<p align="center">
  <img src="./assets/preview-states.png" alt="Состояния виджета и детектор зависания OBS 3 Гц" width="100%" />
</p>
<p align="center">
  <img src="./assets/preview-themes.png" alt="Адаптация к темам KDE Breeze Dark и Breeze Light" width="100%" />
</p>

---

## ✨ Возможности

- **Два компактных таймера** — сверху текущая длительность записи OBS (красный индикатор при записи, оранжевая пауза при приостановке), снизу остаток до заданной цели (по умолчанию `480 минут` / `8 часов`).
- **Умный формат и прогноз завершения** — до 60 секунд отображается `ММ:СС`, начиная с 60 секунд — `ЧЧ:ММ`. При наведении показывается точное время `ЧЧ:ММ:СС` и ожидаемое время окончания в локальном часовом поясе (автоматически сдвигается во время паузы).
- **Кнопка паузы / продолжения** — управление паузой записи прямо с панели KDE (активна только во время записи; паузы не расходуют остаток).
- **Кнопка микрофона OBS** — переключает mute выбранного аудиоисточника только внутри OBS, с мигающей красной точкой (1 Гц), когда микрофон включён.
- **Цветовые предупреждения** — остаток желтеет за заданное число минут до цели и краснеет на `00:00` (запись автоматически не останавливается).
- **Детектор зависания OBS** — если OBS рапортует, что запись идёт, но время записи перестало двигаться (≥ 5 с), или кнопка паузы/микрофона не сработала в течение 1 с, вместо красного кружочка начинает **моргать крупный жёлтый треугольник с `!` (3 Гц)**, подсвечивается не сработавшая кнопка, а в подсказке вместо «уплывающего» прогноза появляется предупреждение о зависании.
- **Автопереподключение и нулевая нагрузка** — чистый QML/JS с прямым подключением по OBS WebSocket v5 (`SHA-256` авторизация), без фоновых демонов, поддержка горизонтальной и вертикальной панели Plasma.

---

## 🖥️ Совместимость

> [!NOTE]
> Работает на **самых последних версиях KDE Plasma 6**.
> Протестировано на **KDE neon 24.04 (User Edition)** с **KDE Plasma 6.8.3** (KDE Frameworks 6.32.0, Qt 6.12.0, Wayland). Проверено и поддерживается начиная с **KDE Plasma 6.6+**.

| Компонент | Требования / Проверено |
| --- | --- |
| **KDE Plasma** | `6.6+` (проверено на `6.8.3`) |
| **ОС (тестовая)** | KDE neon 24.04 (`noble`, Wayland) |
| **OBS Studio** | Любая версия со встроенным **OBS WebSocket 5** (`Сервис → Настройки сервера WebSocket`) |
| **Модуль QML** | `QtWebSockets` (`qml6-module-qtwebsockets` в Debian/Ubuntu/KDE neon) |

---

## 📦 Установка (Linux / KDE Plasma)

### Вариант 1: Готовый верифицированный релиз

1. Скачайте `obs-recording-panel-vX.Y.Z.plasmoid` со страницы [последнего релиза](https://github.com/vlw/obs-recording-panel/releases/latest).
2. *(Опционально)* Проверьте криптографическую аттестацию сборки GitHub и SHA-256:
   ```bash
   gh attestation verify obs-recording-panel-v1.3.0.plasmoid --repo vlw/obs-recording-panel
   sha256sum -c SHA256SUMS.txt
   ```
3. Установите виджет:
   ```bash
   kpackagetool6 --type Plasma/Applet --install obs-recording-panel-v1.3.0.plasmoid
   ```
   Для обновления уже установленного виджета:
   ```bash
   kpackagetool6 --type Plasma/Applet --upgrade obs-recording-panel-v1.3.0.plasmoid
   ```
4. Нажмите правой кнопкой по панели KDE → **Добавить виджеты…** → найдите **OBS · Запись** и добавьте на панель.

### Вариант 2: Сборка из исходников на Linux

Потребуются `bash`, `zip`, `python3`, `sha256sum` и (опционально) `node` для прогона юнит-тестов перед упаковкой.

```bash
git clone https://github.com/vlw/obs-recording-panel.git
cd obs-recording-panel

# Прогнать тесты и собрать dist/obs-recording-panel-v<версия>.plasmoid + SHA256SUMS.txt
./linux/build.sh

# Или сразу собрать и установить / обновить в KDE Plasma:
./linux/build.sh --install
./linux/build.sh --upgrade
```

> [!TIP]
> На Ubuntu / Debian / KDE neon убедитесь, что установлен QML-модуль Qt6 WebSockets:
> ```bash
> sudo apt install qml6-module-qtwebsockets
> ```

---

## ⚙️ Настройка

1. В **OBS Studio** откройте **Сервис → Настройки сервера WebSocket** и включите **Включить сервер WebSocket** (адрес по умолчанию: `ws://127.0.0.1:4455`).
2. Нажмите правой кнопкой по виджету на панели → **Настроить OBS · Запись…**:
   - **WebSocket OBS** (по умолчанию `ws://127.0.0.1:4455`)
   - **Пароль** (хранится стандартным механизмом настроек Plasma)
   - **Имя микрофона в OBS** — нажмите **Получить список источников**, чтобы подтянуть список прямо из OBS и выбрать нужный микрофон
   - **Длительность** (в минутах, по умолчанию `480`), **Порог предупреждения** (в минутах, по умолчанию `15`), **Размер цифр** (в пикселях, по умолчанию `12`)

---

## 🗂️ Структура репозитория

```text
.
├── linux/                 # Исходники виджета KDE Plasma 6, тесты и скрипт сборки (релизная часть)
│   ├── build.sh           # Сборка .plasmoid + SHA256SUMS.txt (поддерживает --install / --upgrade)
│   ├── metadata.json      # Метаданные Plasma/Applet
│   ├── contents/          # QML UI, схема настроек, клиент OBS WebSocket v5 и Logic.js
│   └── tests/             # Юнит-тесты (Node.js) и интеграционный тест (Qt/Python)
├── macos/                 # Экспериментальный порт для строки меню macOS 27 / Apple Silicon (Swift)
├── assets/                # Превью-изображение виджета
└── .github/workflows/     # CI и автоматические верифицированные релизы по тегам
```

> **Версия для macOS:** исходники экспериментального нативного приложения на Swift/AppKit вынесены в [`macos/`](./macos/) (подробности в [`macos/README.md`](./macos/README.md)). Готовые релизы GitHub Releases собираются для **Linux / KDE Plasma**.

---

## 🔐 Автоматические верифицированные релизы

При пуше подписанного тега `vX.Y.Z` (совпадающего с версией в `linux/metadata.json`) автоматически запускается [`.github/workflows/release.yml`](./.github/workflows/release.yml):

1. Прогоняет юнит-тесты (`node linux/tests/check.js`).
2. Проверяет совпадение версии тега и `linux/metadata.json`.
3. Собирает детерминированный пакет `.plasmoid` через `linux/build.sh` и файл `SHA256SUMS.txt`.
4. Формирует криптографическую **аттестацию сборки GitHub (Build Provenance Attestation)** через `actions/attest-build-provenance`.
5. Создаёт GitHub Release и прикрепляет `.plasmoid` и `SHA256SUMS.txt`.

---

## 📄 Лицензия

Распространяется по лицензии [MIT](./LICENSE).
