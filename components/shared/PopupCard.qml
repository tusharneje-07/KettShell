import "../.."
import Quickshell
import Quickshell.Hyprland
import QtQuick

PopupWindow {
  id: root

  required property Item anchorItem
  required property var barWindow
  property var shell: null
  property string popoutKind: ""
  property int margin: 6
  property int contentWidth: 360
  property int contentHeight: 460
  property var workspaceAnchor: null

  default property alias contentItem: contentSurface.data

  readonly property bool genieEnabled: Settings.ui.genie
  readonly property var workspaceIndicator: {
    if (!root.workspaceAnchor) return null
    return root.workspaceAnchor.activeItem || null
  }
  readonly property int genieDirection: {
    if (!root.barWindow) return 0
    if (root.barWindow.barLocation === "bottom") return 1
    if (root.barWindow.barLocation === "left") return 2
    if (root.barWindow.barLocation === "right") return 3
    return 0
  }
  readonly property real genieOriginX: {
    if (!root.workspaceIndicator || !root.barWindow || !root.barWindow.contentItem) return root.contentWidth / 2
    let point = root.barWindow.contentItem.mapFromItem(
      root.workspaceIndicator,
      root.workspaceIndicator.width / 2,
      root.workspaceIndicator.height / 2
    )
    return point.x - popupAnchor.rect.x
  }
  readonly property real genieOriginY: {
    if (!root.workspaceIndicator || !root.barWindow || !root.barWindow.contentItem) return 0
    let point = root.barWindow.contentItem.mapFromItem(
      root.workspaceIndicator,
      root.workspaceIndicator.width / 2,
      root.workspaceIndicator.height / 2
    )
    return point.y - popupAnchor.rect.y
  }

  property real genieProgress: open ? 1 : 0
  property bool genieRunning: false
  property bool genieHasOpened: false
  readonly property bool showing: open || genieRunning

  visible: showing
  color: Colors.transparent
  implicitWidth: contentWidth
  implicitHeight: contentHeight

  property bool open: false

  function close() {
    if (root.shell && typeof root.shell.releasePopout === "function") root.shell.releasePopout(root.popoutKind, root.anchorItem)
    else root.open = false
  }

  Shortcut {
    sequence: "Escape"
    onActivated: root.close()
  }

  HyprlandFocusGrab {
    id: grab
    active: root.open
    windows: [root]
    onCleared: root.close()
  }

  onOpenChanged: {
    if (!open && !root.genieHasOpened) {
      root.genieProgress = 0
      return
    }
    if (open) root.genieHasOpened = true
    root.genieRunning = true
    root.genieProgress = open ? 0 : 1
    genieAnimation.restart()

    if (open) {
      // ensure Hyprland gives keyboard focus to the popup even when
      // the cursor is already inside the popup at open time
      Qt.callLater(() => {
        grab.active = false
        grab.active = true
        contentHolder.forceActiveFocus()
      })
    }
  }

  NumberAnimation {
    id: genieAnimation
    target: root
    property: "genieProgress"
    to: root.open ? 1 : 0
    duration: root.genieEnabled ? 420 : 0
    easing.type: Easing.InOutCubic
    onStopped: root.genieRunning = false
  }

  // when the popup window actually maps, re-prime the grab and Qt focus
  // (mirrors KeyboardPanel's backingWindowVisible prime)
  onBackingWindowVisibleChanged: if (open && backingWindowVisible) Qt.callLater(() => {
    grab.active = false
    grab.active = true
    contentHolder.forceActiveFocus()
  })

  anchor {
    id: popupAnchor
    window: root.barWindow
    adjustment: PopupAdjustment.Slide
    edges: Edges.Top | Edges.Left
    gravity: Edges.Bottom | Edges.Right
    rect.width: 1
    rect.height: 1

    onAnchoring: {
      if (!root.anchorItem || !root.barWindow || !root.barWindow.contentItem) return

      let popupWidth = root.implicitWidth
      let point = root.barWindow.contentItem.mapFromItem(
        root.anchorItem,
        root.anchorItem.width - popupWidth,
        root.anchorItem.height + root.margin
      )
      let maxX = root.barWindow.width - popupWidth - root.margin

      popupAnchor.rect.x = Math.round(Math.max(root.margin, Math.min(point.x, maxX)))
      popupAnchor.rect.y = Math.round(point.y)
    }
  }

  Item {
    id: contentHolder
    width: root.implicitWidth
    height: root.implicitHeight
    focus: true

    Item {
      id: contentSurface
      anchors.fill: parent
    }

    ShaderEffectSource {
      id: genieSource
      sourceItem: contentSurface
      hideSource: root.genieEnabled && root.genieRunning
      live: true
      recursive: false
      smooth: true
      textureSize: Qt.size(contentSurface.width, contentSurface.height)
    }

    ShaderEffect {
      id: genieEffect
      anchors.fill: contentSurface
      visible: root.genieEnabled && root.genieRunning
      property var source: genieSource
      property real progress: root.genieProgress
      property real originX: root.genieOriginX / Math.max(1, root.contentWidth)
      property real originY: root.genieOriginY / Math.max(1, root.contentHeight)
      property real direction: root.genieDirection
      fragmentShader: "genie.frag.qsb"
    }
  }
}
