import QtQuick 2.15

// The same elements as the widgets test applications (qt5_widgets_test_app_embedded, qt6_widgets_test_app_embedded).
// Every item that a test uses has an objectName.
Rectangle {
    id: root

    property int counter: 0

    width: 600
    height: 640
    color: "#fafafa"

    Column {
        x: 20
        y: 20
        width: root.width - 40
        spacing: 12

        Text {
            objectName: "title-label"
            text: "QtWebDriver Quick Test Application"
            font.pixelSize: 24
            font.bold: true
        }

        TestGroupBox {
            width: parent.width
            title: "Simple Buttons"

            Row {
                spacing: 8

                TestButton {
                    objectName: "btn-hello"
                    text: "Say Hello"
                    onClicked: resultText.text = "Hello from QtWebDriver!"
                }
                TestButton {
                    objectName: "btn-goodbye"
                    text: "Say Goodbye"
                    onClicked: resultText.text = "Goodbye!"
                }
                TestButton {
                    objectName: "btn-clear"
                    text: "Clear Message"
                    onClicked: resultText.text = "Message cleared"
                }
            }
        }

        TestGroupBox {
            width: parent.width
            title: "Counter"

            Text {
                objectName: "counter"
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.counter
                font.pixelSize: 32
                font.bold: true
            }

            Row {
                spacing: 8

                TestButton {
                    objectName: "btn-increment"
                    text: "Increment (+1)"
                    onClicked: {
                        root.counter++
                        resultText.text = "Counter incremented to " + root.counter
                    }
                }
                TestButton {
                    objectName: "btn-decrement"
                    text: "Decrement (-1)"
                    onClicked: {
                        root.counter--
                        resultText.text = "Counter decremented to " + root.counter
                    }
                }
                TestButton {
                    objectName: "btn-reset"
                    text: "Reset Counter"
                    onClicked: {
                        root.counter = 0
                        resultText.text = "Counter reset to 0"
                    }
                }
            }
        }

        TestGroupBox {
            width: parent.width
            title: "Text Input"

            Rectangle {
                width: parent.width
                height: 32
                color: "white"
                border.color: "#999999"

                TextInput {
                    id: textInput
                    objectName: "text-input"
                    anchors.fill: parent
                    anchors.margins: 6
                    clip: true
                }

                Text {
                    anchors.fill: textInput
                    visible: textInput.text.length === 0
                    text: "Enter some text here..."
                    color: "#999999"
                }
            }

            TestButton {
                objectName: "btn-submit"
                text: "Submit Text"
                onClicked: resultText.text = textInput.text.length > 0
                           ? "You submitted: " + textInput.text
                           : "No text entered!"
            }
        }

        TestGroupBox {
            width: parent.width
            title: "Result"

            Rectangle {
                width: parent.width
                height: 60
                color: "#f0f0f0"
                border.color: "#cccccc"
                radius: 5

                Text {
                    id: resultText
                    objectName: "result-text"
                    anchors.fill: parent
                    anchors.margins: 10
                    wrapMode: Text.Wrap
                    text: "No actions yet"
                }
            }
        }
    }
}
