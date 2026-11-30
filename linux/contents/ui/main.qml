// SPDX-License-Identifier: MIT
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "../code/Logic.js" as Logic

PlasmoidItem {
    id: root
    property double wallClock: Date.now()
    readonly property string alertBanner: obs.recordingStalled
        ? "⚠ OBS завис: запись не двигается уже " + Logic.exactTime(obs.stalledSeconds)
        : obs.unresponsive
        ? "⚠ OBS не отвечает на запросы"
        : obs.alertMessage
    readonly property string completionHint: !obs.connected || !obs.recordKnown || !obs.recording ? ""
        : obs.hasAlert ? alertBanner
        : obs.duration >= Plasmoid.configuration.targetMinutes * 60 ? "Заданная длительность достигнута"
        : "Завершение ожидается: " + Logic.expectedFinish(wallClock, obs.duration, Plasmoid.configuration.targetMinutes)
          + (obs.paused ? " (если продолжить сейчас)" : "")
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.wallClock = Date.now() }
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground
    toolTipMainText: !obs.connected ? "OBS · Нет соединения"
        : obs.recordingStalled ? "⚠ OBS · Зависание записи!"
        : obs.unresponsive || obs.pauseAlert || obs.micAlert ? "⚠ OBS · Не отвечает!"
        : !obs.recordKnown ? "OBS · Ожидание данных"
        : !obs.recording ? "OBS · Запись не идёт"
        : obs.paused ? "OBS · Пауза"
        : "OBS · Запись"
    toolTipSubText: (alertBanner ? alertBanner + "\n" : "")
        + (obs.errorMessage && obs.errorMessage !== alertBanner ? obs.errorMessage + "\n" : "")
        + ("Записано: " + Logic.exactTime(obs.duration)
        + "\nОсталось: " + Logic.exactTime(Math.max(0, Plasmoid.configuration.targetMinutes * 60 - obs.duration))
        + "\nМикрофон: " + obs.microphone + (obs.micKnown ? (obs.muted ? " · выключен" : " · включён") : " · недоступен"))
    ObsClient {
        id: obs
        serverUrl: Plasmoid.configuration.serverUrl
        password: Plasmoid.configuration.password
        microphone: Plasmoid.configuration.microphone
    }
    fullRepresentation: Panel {
        client: obs
        timeToolTipTitle: root.completionHint || root.toolTipMainText
        timeToolTipText: root.toolTipSubText
        targetMinutes: Plasmoid.configuration.targetMinutes
        warningMinutes: Plasmoid.configuration.warningMinutes
        fontSize: Plasmoid.configuration.fontSize
        vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    }
}
