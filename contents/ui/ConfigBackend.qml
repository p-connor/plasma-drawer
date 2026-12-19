import QtCore 6.3
import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import org.kde.config as KConfig
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

import org.kde.plasma.components as PC3

KCM.SimpleKCM {
    id: root

    //property var cfg_drawerModel: plasmoid.configuration.drawerModel

    TextArea {
        id: modelTextArea

        text: JSON.stringify(JSON.parse(plasmoid.configuration.drawerModel), null, 2);
    }
}

