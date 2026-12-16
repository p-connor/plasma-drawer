import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: root

    property bool showHighlight: true
    property bool allowRepeats: true
    property bool handleDragEvents: false
    property alias interval: dwellTimer.interval
    property alias running: dwellTimer.running
    property alias highlight: highlightRect

    signal triggered

    function restart() {
        dwellTimer.restart();
        if (showHighlight) {
            highlightRect.opacity = 0;
            highlightOpacityAnimator.restart();
        }
    }
    function stop() {
        dwellTimer.stop();
        if (showHighlight) {
            highlight.opacity = 0;
            highlightOpacityAnimator.stop();
        }
    }

    Component.onCompleted: {
        dwellTimer.triggered.connect(root.triggered);
    }

    Rectangle {
        id: highlightRect

        anchors.fill: parent
        color: "white"
        opacity: 0
        visible: dwellTimer.running && root.showHighlight

        NumberAnimation {
            id: highlightOpacityAnimator

            target: highlightRect
            property: "opacity"
            from: 0.05
            to: 0.3
            easing.type: Easing.InCubic
            duration: root.interval
        }
    }
    Timer {
        id: dwellTimer

        interval: Kirigami.Units.longDuration * 4

        onTriggered: function () {
            if (root.allowRepeats) {
                root.restart();
            }
        }
    }
    Loader {
        id: dropAreaLoader

        active: root.handleDragEvents
        anchors.fill: parent

        sourceComponent: Component {
            DropArea {
                id: dropArea

                onEntered: function (event) {
                    root.restart();
                }
                onDropped: function (event) {
                    root.stop();
                    event.ignore();
                }
                onExited: function (event) {
                    root.stop();
                }
            }
        }
    }
}
