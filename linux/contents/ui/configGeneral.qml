// SPDX-License-Identifier: MIT
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: page
    property alias cfg_serverUrl: server.text
    property alias cfg_password: password.text
    property alias cfg_microphone: microphone.text
    property alias cfg_targetMinutes: target.value
    property alias cfg_warningMinutes: warning.value
    property alias cfg_fontSize: size.value

    QQC2.TextField { id: server; Kirigami.FormData.label: "WebSocket OBS:"; placeholderText: "ws://127.0.0.1:4455"; Layout.preferredWidth: 320 }
    QQC2.TextField { id: password; Kirigami.FormData.label: "Пароль:"; echoMode: TextInput.Password; Layout.preferredWidth: 320 }
    QQC2.TextField { id: microphone; Kirigami.FormData.label: "Имя микрофона в OBS:"; placeholderText: "Микр/доп"; Layout.preferredWidth: 320 }
    QQC2.Button { text: "Получить список источников"; onClicked: { preview.serverUrl = server.text; preview.password = password.text; preview.microphone = ""; preview.reconnect(); } }
    QQC2.ComboBox {
        model: preview.inputs
        displayText: currentIndex >= 0 ? currentText : "Источники OBS"
        enabled: preview.connected && count > 0
        Layout.preferredWidth: 320
        onActivated: microphone.text = currentText
    }
    QQC2.Label { text: preview.connected ? "Выберите аудиоисточник своего микрофона." : preview.errorMessage; wrapMode: Text.WordWrap; Layout.maximumWidth: 380; opacity: 0.7 }
    QQC2.SpinBox { id: target; Kirigami.FormData.label: "Длительность, минут:"; from: 1; to: 10080; editable: true }
    QQC2.SpinBox { id: warning; Kirigami.FormData.label: "Предупреждать за, минут:"; from: 0; to: 1440; editable: true }
    QQC2.SpinBox { id: size; Kirigami.FormData.label: "Размер цифр, пикселей:"; from: 8; to: 28; editable: true }
    QQC2.Label {
        Layout.maximumWidth: 400
        wrapMode: Text.WordWrap
        text: "480 минут = 8 часов. До 1 минуты — ММ:СС, начиная с 1 минуты — ЧЧ:ММ. Точное время видно при наведении.\n\nОстаток считается по длительности записи OBS, без пауз. На нуле запись продолжается. Микрофон выключается только в OBS.\n\nПароль хранится в локальных настройках Plasma."
        opacity: 0.7
    }
    ObsClient { id: preview; serverUrl: page.cfg_serverUrl; password: page.cfg_password; microphone: "" }
}
