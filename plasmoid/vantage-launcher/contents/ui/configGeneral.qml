// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_Appearance: appearance.currentIndex
    property alias cfg_middleClickOverview: middle.checked

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: appearance
            Kirigami.FormData.label: i18n("Show:")
            // Same order as the choices of Appearance in main.xml.
            model: [i18n("Workspace indicator"), i18n("Launcher menu button")]
        }

        QQC2.CheckBox {
            id: middle
            // The indicator is the only look with a middle-click target.
            enabled: appearance.currentIndex === 0
            text: i18n("Open the Vantage overview on middle-click")
        }
    }
}
