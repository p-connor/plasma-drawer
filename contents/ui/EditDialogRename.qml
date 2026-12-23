import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.PromptDialog {
    id: root

    property var params: ({
            existingName: undefined
        })
    // Called with (newName)
    property var onSuccessCallback: null

    title: i18n("Rename Item")
    standardButtons: Kirigami.Dialog.Ok | Kirigami.Dialog.Cancel
    preferredWidth: Kirigami.Units.gridUnit * 16

    // Overlay sizing is bugged, so we reparent
    Overlay.modal: Rectangle {
        parent: root.parent
        anchors.fill: parent
        color: "#80000000"
    }

    onAccepted: {
        onSuccessCallback(textField.text);
    }
    Component.onCompleted: {
        let button = standardButton(Kirigami.Dialog.Ok);
        button.enabled = Qt.binding(() => textField.text !== "");
    }

    ColumnLayout {
        TextField {
            id: textField

            Layout.fillWidth: true
            placeholderText: i18n("New name")
            text: params.existingName || ""
        }
    }
}
