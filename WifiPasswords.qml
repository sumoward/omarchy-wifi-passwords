import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "sumoward.wifi-passwords"

  // Financial Times-inspired panel palette: salmon paper, ink text,
  // claret and teal accents, clean rules, Georgia display headings.
  // The bar widget itself stays with the Omarchy theme; theme status
  // colours are kept only for urgent semantics (error feedback).
  readonly property color ftPaper: "#fff1e5"
  readonly property color ftCard: "#fff7ef"
  readonly property color ftInk: "#33302e"
  readonly property color ftMuted: "#66605c"
  readonly property color ftClaret: "#990f3d"
  readonly property color ftTeal: "#0d7680"
  readonly property color ftRule: "#ccc1b7"
  readonly property string ftSerif: "Georgia"

  readonly property string program: decodeURIComponent(Qt.resolvedUrl("omarchy-wifi-passwords").toString().replace(/^file:\/\//, ""))

  property var statusData: null
  property bool popupOpen: false
  property bool refreshPending: false
  property bool busy: false
  property bool hasError: false

  property string editingUuid: ""
  property string editingName: ""
  property bool showPassword: false
  property bool reconnectAfterSave: true
  property string feedbackText: ""
  property bool feedbackIsError: false
  property string pendingPassword: ""

  readonly property var profilesList: statusData && statusData.profiles ? statusData.profiles : []

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  function refresh() {
    if (statusProcess.running) {
      refreshPending = true
      return
    }
    statusProcess.running = true
  }

  function startEdit(profile) {
    editingUuid = profile.uuid
    editingName = profile.name
    passwordInput.text = ""
    showPassword = false
    feedbackText = ""
    feedbackIsError = false
  }

  function cancelEdit() {
    editingUuid = ""
    editingName = ""
    passwordInput.text = ""
    pendingPassword = ""
  }

  function submitPassword() {
    if (!editingUuid || saveProcess.running) return
    if (passwordInput.text.length < 8) {
      feedbackText = "Password must be at least 8 characters."
      feedbackIsError = true
      return
    }
    pendingPassword = passwordInput.text
    passwordInput.text = ""
    busy = true
    feedbackText = ""
    feedbackIsError = false
    var args = ["set-password", "--uuid", editingUuid, "--stdin"]
    if (reconnectAfterSave) args.push("--reconnect")
    saveProcess.command = [root.program].concat(args)
    saveProcess.stdinEnabled = true
    saveProcess.running = true
  }

  function runProfileAction(args) {
    if (actionProcess.running) return
    busy = true
    feedbackText = ""
    feedbackIsError = false
    actionProcess.command = [root.program].concat(args)
    actionProcess.running = true
  }

  Component.onCompleted: refresh()

  Timer {
    interval: 60000
    repeat: true
    running: true
    onTriggered: root.refresh()
  }

  Process {
    id: statusProcess
    command: [root.program, "status", "--json"]
    stdout: StdioCollector {
      onStreamFinished: {
        if (!text.trim()) return
        try {
          root.statusData = JSON.parse(text)
          root.hasError = Boolean(root.statusData.error)
        } catch (err) {
          root.hasError = true
        }
      }
    }
    onExited: function(exitCode) {
      if (exitCode !== 0) root.hasError = true
      if (root.refreshPending) {
        root.refreshPending = false
        Qt.callLater(root.refresh)
      }
    }
  }

  Process {
    id: saveProcess
    stdinEnabled: true
    onStarted: {
      write(root.pendingPassword + "\n")
      root.pendingPassword = ""
      stdinEnabled = false
    }
    stdout: StdioCollector {
      onStreamFinished: {
        if (text.trim()) {
          root.feedbackText = text.trim()
          root.feedbackIsError = false
        }
      }
    }
    stderr: StdioCollector {
      onStreamFinished: {
        if (text.trim()) {
          root.feedbackText = text.trim()
          root.feedbackIsError = true
        }
      }
    }
    onExited: function(exitCode) {
      root.busy = false
      root.pendingPassword = ""
      if (exitCode === 0) {
        root.editingUuid = ""
        root.editingName = ""
      } else {
        root.feedbackIsError = true
      }
      root.refresh()
    }
  }

  Process {
    id: actionProcess
    stdout: StdioCollector {
      onStreamFinished: {
        if (text.trim()) {
          root.feedbackText = text.trim()
          root.feedbackIsError = false
        }
      }
    }
    stderr: StdioCollector {
      onStreamFinished: {
        if (text.trim()) {
          root.feedbackText = text.trim()
          root.feedbackIsError = true
        }
      }
    }
    onExited: function(exitCode) {
      root.busy = false
      if (exitCode !== 0) root.feedbackIsError = true
      root.refresh()
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.statusData && root.statusData.bar_text ? root.statusData.bar_text : "Wi-Fi Keys"
    fixedHeight: vertical ? labelWidth + 16 : -1
    textRotation: vertical ? 90 : 0
    tooltipText: root.statusData && root.statusData.tooltip
      ? root.statusData.tooltip
      : "Edit saved Wi-Fi passwords without forgetting and rejoining."
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) {
        root.refresh()
      } else {
        root.popupOpen = !root.popupOpen
        if (root.popupOpen) root.refresh()
      }
    }
  }

  PopupWindow {
    id: popup
    visible: root.popupOpen
    anchor.item: button
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    implicitWidth: 400
    implicitHeight: Math.min(564, panelContent.implicitHeight + 28)
    color: "transparent"

    Rectangle {
      anchors.fill: parent
      radius: Math.min(Commons.Style.cornerRadius || 2, 3)
      color: root.ftPaper
      border.width: 1
      border.color: root.ftRule

      ColumnLayout {
        id: panelContent
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        Rectangle {
          Layout.fillWidth: true
          height: 3
          color: root.ftClaret
        }

        RowLayout {
          Layout.fillWidth: true
          spacing: 8

          Text {
            text: "Saved Wi-Fi Passwords"
            color: root.ftInk
            font.family: root.ftSerif
            font.pixelSize: Commons.Style.fontBaseSize + 4
            font.bold: true
            Layout.fillWidth: true
          }

          Rectangle {
            implicitWidth: 68
            implicitHeight: 26
            radius: 2
            color: root.ftCard
            border.width: 1
            border.color: root.ftRule
            Text {
              anchors.centerIn: parent
              text: "Refresh"
              color: root.ftTeal
              font.family: Commons.Style.fontFamily
              font.pixelSize: Commons.Style.fontBaseSize - 2
              font.bold: true
            }
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: root.refresh()
            }
          }
        }

        Rectangle {
          Layout.fillWidth: true
          height: 1
          color: root.ftRule
        }

        Rectangle {
          visible: root.feedbackText.length > 0
          Layout.fillWidth: true
          implicitHeight: fbText.implicitHeight + 12
          radius: 2
          color: root.ftCard
          border.width: 1
          border.color: root.feedbackIsError ? Commons.Color.urgent : root.ftTeal

          Text {
            id: fbText
            anchors.fill: parent
            anchors.margins: 6
            text: root.feedbackText
            color: root.feedbackIsError ? root.ftClaret : root.ftTeal
            font.family: Commons.Style.fontFamily
            font.pixelSize: Commons.Style.fontBaseSize - 2
            wrapMode: Text.WordWrap
          }
        }

        Rectangle {
          visible: root.editingUuid.length > 0
          Layout.fillWidth: true
          implicitHeight: editCol.implicitHeight + 16
          radius: 2
          color: root.ftCard
          border.width: 1
          border.color: root.ftTeal

          ColumnLayout {
            id: editCol
            anchors.fill: parent
            anchors.margins: 8
            spacing: 8

            Text {
              text: "Edit password for: " + root.editingName
              color: root.ftInk
              font.family: root.ftSerif
              font.pixelSize: Commons.Style.fontBaseSize
              font.bold: true
              elide: Text.ElideRight
              Layout.fillWidth: true
            }

            Rectangle {
              Layout.fillWidth: true
              implicitHeight: 32
              radius: 2
              color: root.ftPaper
              border.width: 1
              border.color: root.ftRule

              TextInput {
                id: passwordInput
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                verticalAlignment: TextInput.AlignVCenter
                color: root.ftInk
                selectionColor: root.ftTeal
                selectedTextColor: root.ftPaper
                font.family: Commons.Style.fontFamily
                font.pixelSize: Commons.Style.fontBaseSize - 1
                echoMode: root.showPassword ? TextInput.Normal : TextInput.Password
                onAccepted: root.submitPassword()
              }
            }

            RowLayout {
              Layout.fillWidth: true
              spacing: 8

              Rectangle {
                implicitWidth: 68
                implicitHeight: 26
                radius: 2
                color: root.ftPaper
                border.width: 1
                border.color: root.ftRule
                Text {
                  anchors.centerIn: parent
                  text: root.showPassword ? "Hide" : "Show"
                  color: root.ftMuted
                  font.family: Commons.Style.fontFamily
                  font.pixelSize: Commons.Style.fontBaseSize - 2
                }
                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.showPassword = !root.showPassword
                }
              }

              Rectangle {
                Layout.fillWidth: true
                implicitHeight: 26
                radius: 2
                color: root.reconnectAfterSave ? root.ftTeal : root.ftPaper
                border.width: 1
                border.color: root.reconnectAfterSave ? root.ftTeal : root.ftRule
                Text {
                  anchors.centerIn: parent
                  text: "Reconnect after save: " + (root.reconnectAfterSave ? "On" : "Off")
                  color: root.reconnectAfterSave ? root.ftPaper : root.ftInk
                  font.family: Commons.Style.fontFamily
                  font.pixelSize: Commons.Style.fontBaseSize - 2
                }
                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.reconnectAfterSave = !root.reconnectAfterSave
                }
              }
            }

            RowLayout {
              Layout.fillWidth: true
              spacing: 8

              Rectangle {
                Layout.fillWidth: true
                implicitHeight: 30
                radius: 2
                color: root.busy ? root.ftCard : root.ftClaret
                border.width: 1
                border.color: root.busy ? root.ftRule : root.ftClaret
                Text {
                  anchors.centerIn: parent
                  text: root.busy ? "Saving..." : "Save Password"
                  color: root.busy ? root.ftMuted : root.ftPaper
                  font.family: Commons.Style.fontFamily
                  font.pixelSize: Commons.Style.fontBaseSize - 1
                  font.bold: true
                }
                MouseArea {
                  anchors.fill: parent
                  enabled: !root.busy
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.submitPassword()
                }
              }

              Rectangle {
                implicitWidth: 74
                implicitHeight: 30
                radius: 2
                color: root.ftPaper
                border.width: 1
                border.color: root.ftRule
                Text {
                  anchors.centerIn: parent
                  text: "Cancel"
                  color: root.ftInk
                  font.family: Commons.Style.fontFamily
                  font.pixelSize: Commons.Style.fontBaseSize - 1
                }
                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.cancelEdit()
                }
              }
            }
          }
        }

        Rectangle {
          Layout.fillWidth: true
          implicitHeight: Math.max(60, Math.min(240, listCol.implicitHeight + 14))
          radius: 2
          color: root.ftCard
          border.width: 1
          border.color: root.ftRule
          clip: true

          ColumnLayout {
            id: listCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 8
            spacing: 6

            Text {
              visible: root.profilesList.length === 0
              text: root.hasError ? "NetworkManager (nmcli) unavailable." : "No saved Wi-Fi profiles found."
              color: root.hasError ? root.ftClaret : root.ftMuted
              font.family: Commons.Style.fontFamily
              font.pixelSize: Commons.Style.fontBaseSize - 2
            }

            Repeater {
              model: root.profilesList.slice(0, 8)

              RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                  width: 8
                  height: 8
                  radius: 4
                  color: modelData.active ? root.ftTeal : root.ftRule
                  border.width: 1
                  border.color: modelData.active ? root.ftTeal : root.ftMuted
                }

                Text {
                  text: modelData.name
                  color: root.ftInk
                  font.family: modelData.active ? root.ftSerif : Commons.Style.fontFamily
                  font.pixelSize: Commons.Style.fontBaseSize - 1
                  font.bold: modelData.active
                  elide: Text.ElideRight
                  Layout.fillWidth: true
                }

                Rectangle {
                  implicitWidth: 94
                  implicitHeight: 24
                  radius: 2
                  color: root.ftPaper
                  border.width: 1
                  border.color: root.ftTeal
                  Text {
                    anchors.centerIn: parent
                    text: "Edit Password"
                    color: root.ftTeal
                    font.family: Commons.Style.fontFamily
                    font.pixelSize: Commons.Style.fontBaseSize - 2
                    font.bold: true
                  }
                  MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.startEdit(modelData)
                  }
                }

                Rectangle {
                  visible: !modelData.active
                  implicitWidth: 64
                  implicitHeight: 24
                  radius: 2
                  color: root.ftPaper
                  border.width: 1
                  border.color: root.ftRule
                  Text {
                    anchors.centerIn: parent
                    text: "Connect"
                    color: root.ftInk
                    font.family: Commons.Style.fontFamily
                    font.pixelSize: Commons.Style.fontBaseSize - 2
                  }
                  MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.runProfileAction(["connect", "--uuid", modelData.uuid])
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
