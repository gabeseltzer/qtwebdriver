import QtQuick 2.15

// A push button made of plain Qt Quick items, so the application only needs the QtQuick module.
Rectangle {
    id: root

    property alias text: label.text
    signal clicked()

    width: 160
    height: 36
    radius: 4
    color: mouse.pressed ? "#c8c8c8" : "#e8e8e8"
    border.color: "#999999"

    Text {
        id: label
        anchors.centerIn: parent
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        onClicked: root.clicked()
    }
}
