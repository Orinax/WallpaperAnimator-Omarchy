import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Animated wallpapers. The bar icon opens a card of every video you have saved
// from Wallpaper Animator (and the loops Omarchy's own themes ship). Click a
// tile to play it; the palette button on a tile also recolors the desktop to
// match. All the work is done by the `wallanim` script; this is its front end.
BarWidget {
  id: root
  moduleName: "orinax.wallanim"

  property bool popupOpen: false
  property var items: []
  property bool paused: false
  property bool busy: false
  property string busyText: ""
  property string message: ""
  property bool messageIsError: false

  // The script ships inside this plugin, so `omarchy plugin add` installs both.
  readonly property string tool: decodeURIComponent(String(Qt.resolvedUrl("bin/wallanim")).replace(/^file:\/\//, ""))
  readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/wallanim/"
  readonly property var mine: items.filter(function(it) { return it.source === "mine" })
  readonly property var stock: items.filter(function(it) { return it.source === "omarchy" })
  readonly property var playing: items.filter(function(it) { return it.current })[0] || null

  readonly property string glyphBar: "\u{F1705}"      // md-movie_open_play
  readonly property string glyphAdd: "\u{F0C94}"      // md-link_plus
  readonly property string glyphPause: "\u{F03E4}"    // md-pause
  readonly property string glyphPlay: "\u{F040A}"     // md-play
  readonly property string glyphTheme: "\u{F03D8}"    // md-palette
  readonly property string glyphFolder: "\u{F024B}"   // md-folder

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  function close() { popupOpen = false }

  // Every monitor's bar has its own copy; keep them showing the same list.
  function peers() {
    return bar && typeof bar.moduleWidgets === "function" ? bar.moduleWidgets(moduleName) : []
  }

  function refresh() {
    if (!listProc.running) listProc.running = true
    if (!statusProc.running) statusProc.running = true
  }

  function refreshAll() {
    var p = peers()
    for (var i = 0; i < p.length; i++) if (p[i] && typeof p[i].refresh === "function") p[i].refresh()
    if (p.indexOf(root) === -1) refresh()
  }

  // Keep only well-formed entries, and only posters from our own cache.
  function sanitize(raw) {
    if (!Array.isArray(raw)) return []
    var out = []
    for (var i = 0; i < raw.length && out.length < 300; i++) {
      var it = raw[i]
      if (!it || typeof it.file !== "string" || it.file.charAt(0) !== "/") continue
      var poster = typeof it.poster === "string" && it.poster.indexOf(root.cacheDir) === 0 ? it.poster : ""
      out.push({
        file: it.file.slice(0, 1000),
        name: String(it.name || "").slice(0, 80),
        poster: poster,
        source: it.source === "omarchy" ? "omarchy" : "mine",
        theme: String(it.theme || "").slice(0, 80),
        current: it.current === true,
        themeCurrent: it.themeCurrent === true
      })
    }
    return out
  }

  function run(args, label) {
    if (busy) return
    busy = true
    busyText = label
    message = ""
    actionProc.command = [root.tool].concat(args)
    actionProc.running = true
  }

  function lastLine(text) {
    var lines = String(text || "").trim().split("\n")
    return lines[lines.length - 1].replace(/^wallanim: /, "").slice(0, 160)
  }

  onPopupOpenChanged: if (popupOpen) refresh()
  Component.onCompleted: refresh()

  Process {
    id: listProc
    command: [root.tool, "list", "--json"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var parsed = null
        try { parsed = JSON.parse(text) } catch (e) { parsed = null }
        if (parsed) root.items = root.sanitize(parsed)
      }
    }
  }

  Process {
    id: statusProc
    command: ["owe", "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try { root.paused = JSON.parse(text).manual_pause === true } catch (e) {}
      }
    }
  }

  Process {
    id: actionProc
    stdout: StdioCollector { id: actionOut; waitForEnd: true }
    stderr: StdioCollector { id: actionErr; waitForEnd: true }
    onExited: function(exitCode) {
      root.busy = false
      root.busyText = ""
      if (exitCode !== 0) {
        root.messageIsError = true
        root.message = root.lastLine(actionErr.text) || strings.t("error.generic")
      } else {
        root.messageIsError = false
        root.message = root.lastLine(actionOut.text)
      }
      root.refreshAll()
    }
  }

  ShellIpc {
    target: "orinax.wallanim"
    function toggle(): void { root.popupOpen = !root.popupOpen }
    function next(): void { root.run(["next"], strings.t("busy.playing")) }
    function add(): void { root.run(["add"], strings.t("busy.adding")) }
  }

  // ---- The bar icon ----

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.glyphBar
    tooltipText: (root.playing ? strings.t("tooltip.playing").arg(root.playing.name) : strings.t("tooltip.idle"))
      + "\n" + strings.t("tooltip.hint")
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) root.run(["next"], strings.t("busy.playing"))
      else if (mouseButton === Qt.MiddleButton) root.run([root.paused ? "resume" : "pause"], "")
      else root.popupOpen = !root.popupOpen
    }
  }

  // ---- The card ----

  component Label: Text {
    textFormat: Text.PlainText
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    elide: Text.ElideRight
  }

  component Tile: Item {
    id: tile
    required property var modelData
    readonly property bool hot: tileMouse.containsMouse || themeButton.hot
    width: Math.floor((lists.width - Style.space(8) * 2) / 3) - 1
    height: thumb.height + Style.space(4) + nameLabel.implicitHeight

    Rectangle {
      id: thumb
      width: parent.width
      height: Math.round(width * 9 / 16)
      radius: Style.cornerRadius
      clip: true
      color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.08)
      border.width: tile.modelData.current ? Style.space(2) : (tile.hot ? 1 : 0)
      border.color: tile.modelData.current ? Commons.Color.accent : Commons.Color.popups.text

      SizedImage {
        anchors.fill: parent
        anchors.margins: parent.border.width
        url: tile.modelData.poster ? Util.fileUrl(tile.modelData.poster) : ""
        crop: true
      }

      MouseArea {
        id: tileMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: function(mouse) {
          if (mouse.button === Qt.RightButton) root.run(["theme", tile.modelData.file], strings.t("busy.theming").arg(tile.modelData.name))
          else root.run(["set", tile.modelData.file], strings.t("busy.playing"))
        }
      }

      Button {
        id: themeButton
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Style.space(3)
        visible: tile.hot || tile.modelData.themeCurrent
        iconText: root.glyphTheme
        background: Qt.rgba(Commons.Color.popups.background.r, Commons.Color.popups.background.g, Commons.Color.popups.background.b, 0.85)
        selected: tile.modelData.themeCurrent
        tooltipText: tile.modelData.source === "omarchy"
          ? strings.t("tile.themeStock").arg(tile.modelData.theme)
          : strings.t("tile.themeMine")
        onClicked: root.run(["theme", tile.modelData.file], strings.t("busy.theming").arg(tile.modelData.name))
      }
    }

    Label {
      id: nameLabel
      anchors.top: thumb.bottom
      anchors.topMargin: Style.space(4)
      width: parent.width
      text: tile.modelData.name
      font.pixelSize: Style.font.caption
      opacity: tile.modelData.current ? 1 : 0.75
      font.bold: tile.modelData.current
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(132) * 3 + Style.space(8) * 2)
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(10)

      Item {
        width: parent.width
        height: Math.max(title.implicitHeight, actions.implicitHeight)

        Label {
          id: title
          anchors.left: parent.left
          anchors.right: actions.left
          anchors.verticalCenter: parent.verticalCenter
          text: strings.t("title")
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }

        Row {
          id: actions
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(4)

          Button {
            iconText: root.glyphAdd
            text: strings.t("action.add")
            bordered: true
            selected: true
            tooltipText: strings.t("action.addHint")
            onClicked: root.run(["add"], strings.t("busy.adding"))
          }
          Button {
            iconText: root.paused ? root.glyphPlay : root.glyphPause
            bordered: true
            tooltipText: root.paused ? strings.t("action.resume") : strings.t("action.pause")
            onClicked: root.run([root.paused ? "resume" : "pause"], "")
          }
          Button {
            iconText: root.glyphFolder
            bordered: true
            tooltipText: strings.t("action.folder")
            onClicked: Util.execArgv(["sh", "-c", "xdg-open \"$(\"$1\" dir)\"", "sh", root.tool])
          }
        }
      }

      Label {
        width: parent.width
        visible: root.busy || root.message !== ""
        text: root.busy ? root.busyText : root.message
        color: root.messageIsError ? Commons.Color.urgent : Commons.Color.popups.text
        opacity: root.busy ? 0.7 : 1
        font.pixelSize: Style.font.bodySmall
        wrapMode: Text.Wrap
        elide: Text.ElideNone
      }

      Flickable {
        id: scroller
        width: parent.width
        height: Math.min(lists.implicitHeight, Style.space(430))
        onContentHeightChanged: if (contentY > Math.max(0, contentHeight - height)) contentY = 0
        contentHeight: lists.implicitHeight
        clip: true
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds

        Column {
          id: lists
          width: parent.width
          spacing: Style.space(8)

          Label {
            text: strings.t("section.mine")
            font.bold: true
            font.pixelSize: Style.font.bodySmall
            opacity: 0.8
          }

          Label {
            visible: root.mine.length === 0
            width: parent.width
            text: strings.t("empty")
            wrapMode: Text.Wrap
            elide: Text.ElideNone
            opacity: 0.6
            font.pixelSize: Style.font.bodySmall
          }

          Grid {
            columns: 3
            width: parent.width
            spacing: Style.space(8)
            Repeater { model: root.mine; Tile {} }
          }

          Label {
            visible: root.stock.length > 0
            text: strings.t("section.stock")
            font.bold: true
            font.pixelSize: Style.font.bodySmall
            opacity: 0.8
          }

          Grid {
            columns: 3
            width: parent.width
            spacing: Style.space(8)
            Repeater { model: root.stock; Tile {} }
          }
        }
      }

      Label {
        width: parent.width
        text: strings.t("footer")
        wrapMode: Text.Wrap
        elide: Text.ElideNone
        opacity: 0.55
        font.pixelSize: Style.font.caption
      }
    }
  }
}
