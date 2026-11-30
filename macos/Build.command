#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"
if [[ "$(uname -s)" != Darwin || "$(uname -m)" != arm64 ]]; then
    echo "Сборка предназначена для Mac с Apple Silicon (M1 и новее)."
    exit 1
fi
if ! xcrun --find swift >/dev/null 2>&1; then
    echo "Нужны бесплатные Command Line Tools от Apple."
    echo "Выполните: xcode-select --install"
    echo "После установки снова откройте Build.command."
    exit 1
fi
MAJOR="$(sw_vers -productVersion | cut -d. -f1)"
if (( MAJOR < 27 )); then
    echo "Требуется macOS 27 или новее."
    exit 1
fi
SDK_VERSION="$(xcrun --sdk macosx --show-sdk-version)"
SDK_MAJOR="${SDK_VERSION%%.*}"
if (( SDK_MAJOR < 27 )); then
    echo "Выбран SDK macOS $SDK_VERSION. Нужен SDK macOS 27 или новее."
    echo "Установите Xcode 27 или Command Line Tools с SDK macOS 27 и выберите их через xcode-select."
    exit 1
fi
export MACOSX_DEPLOYMENT_TARGET=27.0
export SDKROOT="$(xcrun --sdk macosx --show-sdk-path)"
printf '\nПроверка и сборка OBS · Запись для macOS 27 / Apple Silicon…\n'
xcrun swift test --arch arm64
xcrun swift build -c release --arch arm64
BIN="$(xcrun swift build -c release --arch arm64 --show-bin-path)"
APP="$ROOT/dist/OBS Recording.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/OBSRecording" "$APP/Contents/MacOS/OBSRecording"
cp "$ROOT/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/README.md" "$APP/Contents/Resources/README.md"
codesign --force --deep --sign - "$APP"
codesign --verify --deep --strict "$APP"
printf '\nГотово: %s\nПеренесите приложение в «Программы» и откройте его.\n' "$APP"
open -R "$APP"
