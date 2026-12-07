import QtQuick 2.15

// A titled frame; the children are stacked vertically below the title.
Rectangle {
    id: root

    property string title
    default property alias content: body.data

    height: titleText.height + body.implicitHeight + 32
    color: "transparent"
    border.color: "#aaaaaa"
    radius: 4

    Text {
        id: titleText
        x: 12
        y: 8
        text: root.title
        font.bold: true
    }

    Column {
        id: body
        x: 12
        y: titleText.height + 16
        width: root.width - 24
        spacing: 8
    }
}
