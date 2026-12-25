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

    property int cfg_searchPreset: plasmoid.configuration.searchPreset
    property var cfg_searchRunners: plasmoid.configuration.searchRunners

    readonly property bool editable: presets.selected === SearchPresets.Custom

    SearchPresets {
        id: presets

        preset: root.cfg_searchPreset
        customRunners: root.cfg_searchRunners
    }

    function addRunner(runnerId) {
        if (runnerId && !/^\s*$/.test(runnerId) && !cfg_searchRunners.includes(runnerId) && cfg_searchRunners.length < 10000) {
            cfg_searchRunners = [...cfg_searchRunners, runnerId];
        }
    }
    function removeRunner(runnerId) {
        if (runnerId) {
            cfg_searchRunners = cfg_searchRunners.filter(r => r !== runnerId);
        }
    }
    function moveRunner(fromIndex, toIndex) {
        if (fromIndex >= 0 && fromIndex < cfg_searchRunners.length && toIndex >= 0) {
            let arr = [...cfg_searchRunners];
            let element = arr[fromIndex];
            arr.splice(fromIndex, 1);
            arr.splice(toIndex, 0, element);
            cfg_searchRunners = arr;
        }
    }

    Component {
        id: delegateComponent

        ItemDelegate {
            id: listItem

            readonly property bool isActive: presets.runners.includes(modelData)

            contentItem: RowLayout {
                Kirigami.ListItemDragHandle {
                    property int index: presets.runners.indexOf(modelData)
                    property int dropNewIndex

                    enabled: root.editable && isActive
                    listItem: listItem
                    listView: runnerListView

                    onMoveRequested: (oldIndex, newIndex) => {
                        dropNewIndex = newIndex;
                    }
                    onDropped: () => {
                        moveRunner(cfg_searchRunners.indexOf(modelData), dropNewIndex);
                    }
                }
                Label {
                    Layout.fillWidth: true
                    text: {
                        var m = presets.plugins.find(function (item) {
                            return item.id === modelData;
                        });
                        return (m && m.name !== undefined) ? m.name : modelData;
                    }
                }
                CheckBox {
                    enabled: root.editable
                    checked: isActive

                    onToggled: {
                        checked ? addRunner(modelData) : removeRunner(modelData);
                    }
                }
            }
        }
    }
    Column {
        width: parent.width

        RowLayout {
            Label {
                id: presetLabel

                text: i18n("Preset:")
            }
            ComboBox {
                Accessible.name: presetLabel.text
                implicitContentWidthPolicy: ComboBox.WidestText
                model: [i18n("Default"), i18n("Applications Only"), i18n("All"), i18n("Custom")]
                currentIndex: presets.selected

                onActivated: index => root.cfg_searchPreset = index
            }
        }
        Kirigami.Heading {
            text: i18n("Plugin Allowlist")
        }
        Label {
            text: i18n("Note: Selected plugins must also be enabled in System Settings")
            font.italic: true
        }
        Button {
            enabled: KConfig.KAuthorized.authorizeControlModule("kcm_plasmasearch")
            icon.name: "settings-configure"
            text: i18nc("@action:button", "Configure Enabled Search Plugins…")

            onClicked: KCM.KCMLauncher.openSystemSettings("kcm_plasmasearch")
        }
        Kirigami.Separator {
            width: parent.width
        }
        ListView {
            id: runnerListView

            model: [...presets.runners, ...presets.allRunners.filter(id => !presets.runners.includes(id))]
            width: parent.width
            height: contentItem.height
            interactive: false

            delegate: Loader {
                required property var modelData

                width: runnerListView.width
                sourceComponent: delegateComponent
            }
        }
        Kirigami.Separator {
            width: parent.width
        }
        Item {
            Kirigami.FormData.isSection: true
        }
        Kirigami.Heading {
            level: 2
            text: i18n("Custom Search Plugins")
        }
        Label {
            text: i18n("Add any custom plugins you've installed")
        }
        RowLayout {
            enabled: root.editable

            Label {
                text: i18n("Plugin ID:")
            }
            TextField {
                id: insertTextField

                Keys.onPressed: event => {
                    if ((event.key == Qt.Key_Enter || event.key == Qt.Key_Return)) {
                        event.accepted = true;
                        addRunner(insertTextField.text);
                        insertTextField.text = "";
                    }
                }
            }
            PC3.ToolButton {
                icon.name: "edit-add"

                onClicked: {
                    addRunner(insertTextField.text);
                    insertTextField.text = "";
                }
            }
        }
    }
}
