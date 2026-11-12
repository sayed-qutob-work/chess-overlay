import QtQuick
import Quickshell
import Quickshell.Io
import qs.Ui
import qs.Commons

// Chess overlay: open Chess.com at full-page size to start a game, shrink it
// into a see-through overlay in a corner and back, and set the board size,
// corner, edge gap and opacity. Everything goes through bin/chess-overlay,
// which owns the settings file and the Hyprland side; this panel only shows
// its state and runs it.
Panel {
  id: root
  moduleName: "io.github.sayed-qutob-work.chess-overlay"
  ipcTarget: "io.github.sayed-qutob-work.chess-overlay"

  // The repo is the plugin folder, and the shell loads this file from it by
  // file:// URL, so the script sits at bin/chess-overlay from here.
  readonly property string script: decodeURIComponent(
    Qt.resolvedUrl("bin/chess-overlay").toString().replace(/^file:\/\//, ""))

  readonly property var corners: [
    { label: "↖", corner: "top-left", tip: "Top left" },
    { label: "↗", corner: "top-right", tip: "Top right" },
    { label: "↙", corner: "bottom-left", tip: "Bottom left" },
    { label: "↘", corner: "bottom-right", tip: "Bottom right" }
  ]

  // Mirrors `chess-overlay status`. Not named `opacity`: that would fade this
  // bar button itself.
  property int board: 560
  property string corner: "bottom-right"
  property int gap: 40
  property real overlayOpacity: 0.5
  property bool installed: true
  property bool overlayOpen: false
  property bool fullPage: false
  property string error: ""

  // Commands run one at a time, in the order given, then the state is re-read
  property var queue: []

  function run(args) {
    queue.push(args)
    if (!actionProc.running) runNext()
  }

  function runNext() {
    if (queue.length === 0) {
      statusProc.running = true
      return
    }
    actionProc.command = [root.script].concat(queue.shift())
    actionProc.running = true
  }

  function readStatus(text) {
    var lines = String(text || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
      var parts = lines[i].split("=")
      if (parts.length !== 2) continue
      var value = parts[1].trim()
      switch (parts[0]) {
      case "board": board = parseInt(value, 10); break
      case "corner": corner = value; break
      case "gap": gap = parseInt(value, 10); break
      case "opacity": overlayOpacity = parseFloat(value); break
      case "installed": installed = value === "true"; break
      case "open": overlayOpen = value === "true"; break
      case "full": fullPage = value === "true"; break
      }
    }
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  onOpenedChanged: if (opened) statusProc.running = true
  Component.onCompleted: statusProc.running = true

  Process {
    id: actionProc
    stderr: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.error = String(text || "").trim()
    }
    onStarted: root.error = ""
    onExited: root.runNext()
  }

  Process {
    id: statusProc
    command: [root.script, "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.readStatus(text)
    }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰡘"
    tooltipText: "Chess overlay"
    onPressed: function(b) { root.toggle() }
  }

  PopupCard {
    id: popup
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    contentWidth: popup.fittedContentWidth(Style.space(300))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(12)

      // ---------- first run: the Hyprland rules ----------
      Column {
        visible: !root.installed
        width: parent.width
        spacing: Style.space(12)

        Header {
          text: "SET UP"
        }

        Note {
          text: "Chess overlay needs window rules in Hyprland's config, so the Chess.com "
            + "window opens floating, pinned and see-through. Set up writes "
            + "~/.config/hypr/chess-overlay.lua and adds one line to hyprland.lua "
            + "(backed up first). `chess-overlay uninstall` removes both."
        }

        Pill {
          width: parent.width
          text: "Set up"
          onClicked: root.run(["install"])
        }
      }

      // ---------- game: Chess.com's own New Game panel, on the full page ----------
      Header {
        visible: root.installed
        text: "GAME"
      }

      Grid {
        id: gameRow
        visible: root.installed
        width: parent.width
        columns: 3
        spacing: Style.spacing.xs

        readonly property real cellWidth: (width - spacing * (columns - 1)) / columns

        Pill {
          width: gameRow.cellWidth
          text: "Play"
          tooltipText: "Chess.com at full size, with its New Game panel beside the board"
          onClicked: {
            root.run(["play"])
            root.close()
          }
        }

        Pill {
          width: gameRow.cellWidth
          text: root.fullPage ? "Overlay" : "Full page"
          tooltipText: root.fullPage ? "Shrink it into the corner, see-through" : "Chess.com's full page: resign, draw, rematch, chat"
          enabled: root.overlayOpen
          onClicked: root.run(["full"])
        }

        Pill {
          width: gameRow.cellWidth
          text: "Close"
          enabled: root.overlayOpen
          onClicked: root.run(["close"])
        }
      }

      Note {
        visible: root.installed && root.overlayOpen && root.fullPage
        text: "Started a game? Press Overlay to shrink it into the corner."
      }

      Note {
        visible: root.error !== ""
        text: root.error
      }

      // ---------- look: applied to an open overlay straight away ----------
      PanelSeparator {
        visible: root.installed
        foreground: root.bar.foreground
      }

      SettingSlider {
        visible: root.installed
        title: "BOARD SIZE"
        valueText: Math.round(dragging ? liveValue : value) + " px"
        // Chess.com draws whole-pixel squares, so the board is a multiple of 8
        minimum: 320
        maximum: 760
        step: 8
        integer: true
        value: root.board
        onReleased: function(v) {
          root.board = Math.round(v / 8) * 8
          root.run(["set", "board", String(root.board)])
        }
      }

      SettingSlider {
        visible: root.installed
        title: "OPACITY"
        valueText: Math.round((dragging ? liveValue : value) * 100) + "%"
        minimum: 0.2
        maximum: 1
        step: 0.05
        value: root.overlayOpacity
        onReleased: function(v) {
          root.overlayOpacity = v
          root.run(["opacity", v.toFixed(2)])
        }
      }

      // ---------- position ----------
      PanelSeparator {
        visible: root.installed
        foreground: root.bar.foreground
      }

      Header {
        visible: root.installed
        text: "CORNER"
      }

      Grid {
        id: cornerRow
        visible: root.installed
        width: parent.width
        columns: root.corners.length
        spacing: Style.spacing.xs

        readonly property real cellWidth: (width - spacing * (columns - 1)) / columns

        Repeater {
          model: root.corners

          Pill {
            required property var modelData

            width: cornerRow.cellWidth
            text: modelData.label
            tooltipText: modelData.tip
            active: root.corner === modelData.corner
            onClicked: {
              root.corner = modelData.corner
              root.run(["set", "corner", modelData.corner])
            }
          }
        }
      }

      SettingSlider {
        visible: root.installed
        title: "GAP FROM EDGES"
        valueText: Math.round(dragging ? liveValue : value) + " px"
        minimum: 0
        maximum: 400
        step: 10
        integer: true
        value: root.gap
        onReleased: function(v) {
          root.gap = Math.round(v)
          root.run(["set", "gap", String(root.gap)])
        }
      }
    }
  }

  component Header: PanelSectionHeader {
    foreground: root.bar.foreground
    fontFamily: root.bar.fontFamily
  }

  component Note: Text {
    width: parent ? parent.width : 0
    textFormat: Text.PlainText
    color: Qt.darker(root.bar.foreground, 1.2)
    font.family: root.bar.fontFamily
    font.pixelSize: Style.font.caption
    wrapMode: Text.WordWrap
    lineHeight: 1.1
  }

  component Pill: Button {
    fontSize: Style.font.caption
    foreground: root.bar.foreground
    fontFamily: root.bar.fontFamily
    horizontalPadding: Style.spacing.sm
    verticalPadding: Style.spacing.controlPaddingY
    bordered: true
    opacity: enabled ? 1.0 : 0.45
  }

  // Section header with the current value on the right, over a slider. The
  // value only goes out on release, so dragging doesn't fire a command per step.
  component SettingSlider: Column {
    id: setting

    property string title: ""
    property string valueText: ""
    property alias minimum: slider.minimum
    property alias maximum: slider.maximum
    property alias step: slider.step
    property alias integer: slider.integer
    property alias value: slider.value
    readonly property alias liveValue: slider.liveValue
    readonly property alias dragging: slider.dragging

    signal released(real value)

    width: parent ? parent.width : 0
    spacing: Style.space(6)

    Item {
      width: parent.width
      implicitHeight: Math.max(settingHeader.implicitHeight, settingValue.implicitHeight)

      Header {
        id: settingHeader
        text: setting.title
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
      }

      Text {
        id: settingValue
        textFormat: Text.PlainText
        text: setting.valueText
        color: Qt.darker(root.bar.foreground, 1.4)
        font.family: root.bar.fontFamily
        font.pixelSize: Style.font.caption
        font.bold: true
        anchors.right: parent.right
        anchors.rightMargin: Style.space(6)
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    PanelSlider {
      id: slider
      bar: root.bar
      width: parent.width
      onReleased: function(v) { setting.released(v) }
    }
  }
}
