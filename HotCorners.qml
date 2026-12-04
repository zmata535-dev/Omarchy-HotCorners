import QtQuick
import Quickshell
import Quickshell.Io

// Keep the service entry point lightweight while Dim-It has dimmed the
// display. The runtime owns the layer-shell trigger windows, so turning its
// Loader off releases those resources without removing this service.
Item {
  id: root

  property bool screenDimmed: false
  property bool barGrayActive: false
  property bool dimItStatusLoaded: false
  property int startupStatusAttempts: 0
  readonly property var hotzoneWindows: runtimeLoader.item
    ? runtimeLoader.item.hotzoneWindows : []

  function readDimItStatus(raw) {
    if (dimItStatusLoaded) return
    try {
      var status = JSON.parse(String(raw || ""))
      if (!status || typeof status.isDimmed !== "boolean") throw new Error("missing dim state")
      screenDimmed = status && status.isDimmed === true
      barGrayActive = status.barGrayActive === true || status.barTimerIdle === true
      dimItStatusLoaded = true
    } catch (e) {
      // If Dim-It is unavailable, keep Column Control available.
      screenDimmed = false
    }
  }

  function syncRuntime() {
    Quickshell.execDetached([
      "omarchy-shell", "cmenu", "setScreenDimmed", screenDimmed ? "true" : "false"
    ])
    Quickshell.execDetached([
      "omarchy-shell", "cmenu", "setBarGrayActive", barGrayActive ? "true" : "false"
    ])
    if (!runtimeLoader.item) return
    runtimeLoader.item.barGrayActive = barGrayActive
  }

  function requestDimItStatus() {
    if (dimItStatusLoaded || startupStatusAttempts >= 5 || dimItStatusProcess.running) return
    startupStatusAttempts++
    dimItStatusProcess.running = true
  }

  onBarGrayActiveChanged: {
    if (barGrayActive && dimItStatusProcess.running) dimItStatusProcess.running = false
    syncRuntime()
  }
  onScreenDimmedChanged: syncRuntime()

  Process {
    id: dimItStatusProcess
    command: ["omarchy-shell", "dim-it.service", "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.readDimItStatus(String(text || ""))
    }
    onExited: function(exitCode) {
      if (exitCode !== 0) root.screenDimmed = false
    }
  }

  Timer {
    id: startupStatusTimer
    interval: 2000
    running: !root.screenDimmed && !root.dimItStatusLoaded && root.startupStatusAttempts < 5
    repeat: true
    onTriggered: root.requestDimItStatus()
  }

  Component.onCompleted: requestDimItStatus()
  Component.onDestruction: {
    // Release the status helper and every layer-shell window owned by runtime.
    startupStatusTimer.stop()
    dimItStatusProcess.running = false
    runtimeLoader.active = false
  }

  IpcHandler {
    target: "hotcorners.service"
    function setScreenDimmed(value: string): void {
      root.screenDimmed = value === "true"
      root.dimItStatusLoaded = true
    }
    function setBarGrayActive(value: string): void {
      root.barGrayActive = value === "true"
      root.dimItStatusLoaded = true
    }
  }

  Loader {
    id: runtimeLoader
    anchors.fill: parent
    active: !root.screenDimmed && !root.barGrayActive
    source: Qt.resolvedUrl("HotCornersRuntime.qml")
    onLoaded: root.syncRuntime()
  }
}
