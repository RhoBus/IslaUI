/*
    SPDX-FileCopyrightText: 2014 Aleix Pol Gonzalez <aleixpol@blue-systems.com>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick

Item {
    id: root
    property bool debug: false
    property string notification
    signal clearPassword()
    signal notificationRepeated()

    // These are magical properties that kscreenlocker looks for
    property bool viewVisible: false

    LayoutMirroring.enabled: Application.layoutDirection === Qt.RightToLeft
    LayoutMirroring.childrenInherit: true

    implicitWidth: 800
    implicitHeight: 600

    // Si la versión completa no carga en este Plasma, entra la de respaldo (el error queda en el registro)
    Loader {
        anchors.fill: parent
        focus: true
        source: "LockScreenUi.qml"
        onStatusChanged: if (status === Loader.Error && String(source).indexOf("Simple") < 0) {
            console.warn("IslaUI: el bloqueo completo no cargó; se usa LockScreenSimple.qml")
            source = "LockScreenSimple.qml"
        }
    }
}
