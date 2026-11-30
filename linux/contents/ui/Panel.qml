// SPDX-License-Identifier: MIT
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import "../code/Logic.js" as Logic

GridLayout {
    id: panel
    required property var client
    property int targetMinutes: 480
    property int warningMinutes: 15
    property int fontSize: 12
    property bool vertical: false
    property string timeToolTipTitle: "OBS · Запись"
    property string timeToolTipText: ""
    readonly property real remaining: Math.max(0, targetMinutes * 60 - client.duration)
    columns: vertical ? 1 : 3
    rowSpacing: 2
    columnSpacing: 2
    implicitWidth: vertical ? 64 : 144
    implicitHeight: vertical ? 108 : 40
    Layout.minimumWidth: vertical ? 48 : timeColumn.implicitWidth + 66
    Layout.preferredWidth: implicitWidth
    Layout.minimumHeight: vertical ? 104 : 30
    Layout.preferredHeight: implicitHeight

    PlasmaCore.ToolTipArea {
        id: timeTip
        objectName: "recordingTimeToolTip"
        Layout.alignment: Qt.AlignCenter
        Layout.fillWidth: true
        implicitWidth: timeColumn.implicitWidth
        implicitHeight: timeColumn.implicitHeight
        mainText: panel.timeToolTipTitle
        subText: panel.timeToolTipText
        location: PlasmaCore.Types.BottomEdge
        interactive: false
        active: true
        ColumnLayout {
            id: timeColumn
            anchors.centerIn: parent
            width: parent.width
            spacing: 1
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 5
            Item {
                Layout.preferredWidth: 10
                Layout.preferredHeight: 10
                readonly property bool activeRecord: panel.client.connected && panel.client.recordKnown && panel.client.recording
                Rectangle {
                    anchors.centerIn: parent
                    width: 8; height: 8; radius: 4
                    color: parent.activeRecord ? "#ef4444" : Kirigami.Theme.disabledTextColor
                    visible: !parent.activeRecord || !panel.client.paused
                }
                Row {
                    anchors.centerIn: parent
                    spacing: 2
                    visible: parent.activeRecord && panel.client.paused
                    Rectangle { width: 3; height: 10; radius: 0.5; color: "#f59e0b" }
                    Rectangle { width: 3; height: 10; radius: 0.5; color: "#f59e0b" }
                }
            }
            PC.Label {
                text: panel.client.connected && panel.client.recordKnown ? Logic.formatTime(panel.client.duration) : "--:--"
                font.family: "monospace"
                font.pixelSize: panel.fontSize
                font.bold: true
                opacity: panel.client.paused ? 0.6 : 1
                Accessible.name: "Время записи " + Logic.exactTime(panel.client.duration)
            }
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Kirigami.Theme.textColor
            opacity: 0.25
        }
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 5
            Item {
                Layout.preferredWidth: 10
                Layout.preferredHeight: 10
                opacity: 0.75
                Rectangle {
                    anchors.fill: parent
                    radius: 5
                    color: "transparent"
                    border.width: 1
                    border.color: Kirigami.Theme.textColor
                }
                Rectangle { x: 4.5; y: 2; width: 1; height: 3.5; color: Kirigami.Theme.textColor }
                Rectangle { x: 4.5; y: 4.5; width: 3; height: 1; color: Kirigami.Theme.textColor }
            }
            PC.Label {
                text: panel.client.connected && panel.client.recordKnown ? Logic.formatTime(panel.remaining) : "--:--"
                font.family: "monospace"
                font.pixelSize: panel.fontSize
                color: panel.remaining === 0 ? Kirigami.Theme.negativeTextColor
                     : panel.remaining <= panel.warningMinutes * 60 ? Kirigami.Theme.neutralTextColor : Kirigami.Theme.textColor
                opacity: 0.75
                Accessible.name: "Осталось " + Logic.exactTime(panel.remaining)
            }
        }
    }

    }

    PC.ToolButton {
        id: pauseButton
        Layout.alignment: Qt.AlignCenter
        Layout.preferredWidth: 30
        Layout.preferredHeight: 30
        icon.name: panel.client.paused ? "media-playback-start" : "media-playback-pause"
        enabled: panel.client.connected && panel.client.recordKnown && panel.client.recording && !panel.client.busy
        text: panel.client.paused ? "Продолжить запись" : "Приостановить запись"
        display: PC.AbstractButton.IconOnly
        Accessible.name: text
        PlasmaCore.ToolTipArea {
            anchors.fill: parent
            mainText: pauseButton.text
            location: PlasmaCore.Types.BottomEdge
            interactive: false
            active: !pauseButton.pressed
        }
        onClicked: panel.client.pauseOrResume()
    }
    PC.ToolButton {
        id: micButton
        Layout.alignment: Qt.AlignCenter
        Layout.preferredWidth: 30
        Layout.preferredHeight: 30
        icon.name: panel.client.micKnown && !panel.client.muted ? "microphone-sensitivity-high" : "microphone-sensitivity-muted"
        enabled: panel.client.connected && panel.client.micKnown && !panel.client.busy
        text: !panel.client.micKnown ? "Микрофон недоступен" : panel.client.muted ? "Включить микрофон" : "Выключить микрофон"
        display: PC.AbstractButton.IconOnly
        Accessible.name: text
        PlasmaCore.ToolTipArea {
            anchors.fill: parent
            mainText: micButton.text
            subText: panel.client.microphone
            location: PlasmaCore.Types.BottomEdge
            interactive: false
            active: !micButton.pressed
        }
        onClicked: panel.client.toggleMicrophone()
        Rectangle {
            id: micDot
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 3
            width: 7; height: 7; radius: 3.5
            color: "#ef4444"
            visible: panel.client.connected && panel.client.micKnown && !panel.client.muted
            SequentialAnimation on opacity {
                running: micDot.visible
                loops: Animation.Infinite
                NumberAnimation { from: 1; to: 1; duration: 500 }
                NumberAnimation { from: 0; to: 0; duration: 500 }
            }
        }
    }
}
