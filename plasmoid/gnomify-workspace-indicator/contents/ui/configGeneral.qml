// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_middleClickOverview: middle.checked

    Kirigami.FormLayout {
        QQC2.CheckBox {
            id: middle
            text: i18n("Open the Gnomify overview on middle-click")
        }
    }
}
