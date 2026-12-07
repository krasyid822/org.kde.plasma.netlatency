import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.plasma.components as PlasmaComponents

PlasmoidItem {
    id: root

    preferredRepresentation: compactRepresentation
    Plasmoid.constraintHints: Plasmoid.CanFillArea

    property string latencyValue: "-- ms"
    property string downSpeed: "0 B/s"
    property string upSpeed: "0 B/s"
    property color pingBarColor: "#3daee9"

    readonly property bool useSystemFont: Plasmoid.configuration.useSystemFont
    readonly property int customFontSize: Plasmoid.configuration.customFontSize
    readonly property int barHeight: Plasmoid.configuration.barHeight
    readonly property string targetHost: (Plasmoid.configuration.targetHost || "1.1.1.1").trim() || "1.1.1.1"
    readonly property string fallbackHost: targetHost === "8.8.8.8" ? "1.1.1.1" : "8.8.8.8"
    readonly property int refreshInterval: Plasmoid.configuration.refreshInterval || 500

    property double prevRxBytes: -1
    property double prevTxBytes: -1
    property double prevTimestamp: 0
    property int pingFailCount: 0
    property bool useFallbackHost: false

    readonly property string activePingHost: useFallbackHost ? fallbackHost : targetHost
    readonly property string pingCmd: "ping -c 1 -W 2 " + activePingHost
    readonly property string netDevCmd: "cat /proc/net/dev"

    readonly property font activeFont: {
        var base = Kirigami.Theme.defaultFont
        return Qt.font({
            family: base.family,
            pointSize: root.useSystemFont ? base.pointSize : root.customFontSize,
            weight: base.weight,
            features: { "tnum": 1 }
        })
    }

    TextMetrics {
        id: pingMetrics
        font: root.activeFont
        text: "999 ms"
    }

    TextMetrics {
        id: speedMetrics
        font: root.activeFont
        text: "999,9 KiB/s"
    }

    function formatSpeed(bytesPerSec) {
        if (bytesPerSec < 0) return "0 B/s"
            if (bytesPerSec < 1024) {
                return Math.round(bytesPerSec) + " B/s"
            } else if (bytesPerSec < 1024 * 1024) {
                return (bytesPerSec / 1024).toFixed(1).replace(".", ",") + " KiB/s"
            } else {
                return (bytesPerSec / (1024 * 1024)).toFixed(1).replace(".", ",") + " MiB/s"
            }
    }

    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []

        onNewData: (sourceName, data) => {
            var stdout = data["stdout"] || ""
            var exitCode = data["exit code"]

            if (sourceName.startsWith("ping -c 1 -W 2 ")) {
                if (exitCode === 0 && stdout !== "") {
                    var match = stdout.match(/(?:time|waktu|zeit|temps)=([0-9.,]+)\s*ms/i)
                    if (match && match[1]) {
                        var ms = parseFloat(match[1].replace(",", "."))
                        root.pingFailCount = 0
                        root.latencyValue = Math.round(ms) + " ms"

                        if (ms < 60) {
                            root.pingBarColor = "#3daee9"
                        } else if (ms < 150) {
                            root.pingBarColor = "#f67400"
                        } else {
                            root.pingBarColor = "#da4453"
                        }
                    } else {
                        root.latencyValue = "Err"
                        root.pingBarColor = "#da4453"
                    }
                } else {
                    root.pingFailCount += 1
                    root.useFallbackHost = !root.useFallbackHost
                    if (root.pingFailCount >= 3) {
                        root.latencyValue = "Offline"
                        root.pingBarColor = "#da4453"
                    }
                }
            } else if (sourceName === root.netDevCmd) {
                if (exitCode === 0 && stdout !== "") {
                    var lines = stdout.trim().split("\n")
                    var totalRx = 0
                    var totalTx = 0

                    for (var i = 2; i < lines.length; i++) {
                        var parts = lines[i].trim().split(":")
                        if (parts.length < 2) continue

                            var iface = parts[0].trim()
                            if (iface === "lo" || iface.startsWith("virbr") || iface.startsWith("docker") || iface.startsWith("veth")) {
                                continue
                            }

                            var stats = parts[1].trim().split(/\s+/)
                            if (stats.length >= 9) {
                                totalRx += parseFloat(stats[0]) || 0
                                totalTx += parseFloat(stats[8]) || 0
                            }
                    }

                    var now = Date.now()
                    if (root.prevRxBytes >= 0 && root.prevTimestamp > 0) {
                        var dt = (now - root.prevTimestamp) / 1000.0
                        if (dt > 0) {
                            var rxRate = (totalRx - root.prevRxBytes) / dt
                            var txRate = (totalTx - root.prevTxBytes) / dt
                            root.downSpeed = root.formatSpeed(rxRate)
                            root.upSpeed = root.formatSpeed(txRate)
                        }
                    }

                    root.prevRxBytes = totalRx
                    root.prevTxBytes = totalTx
                    root.prevTimestamp = now
                }
            }

            disconnectSource(sourceName)
        }

        function exec(cmd) {
            if (connectedSources.indexOf(cmd) === -1) {
                connectSource(cmd)
            }
        }
    }

    Timer {
        id: netTimer
        interval: root.refreshInterval
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: executable.exec(root.netDevCmd)
    }

    Timer {
        id: pingTimer
        interval: Math.max(1000, root.refreshInterval)
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: executable.exec(root.pingCmd)
    }

    compactRepresentation: RowLayout {
        spacing: 4
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth
        Layout.maximumWidth: implicitWidth

        // --- PING (P) dengan batang indikator warna ---
        Rectangle {
            width: 4
            height: root.barHeight
            Layout.minimumHeight: root.barHeight
            Layout.preferredHeight: root.barHeight
            Layout.maximumHeight: root.barHeight
            color: root.pingBarColor
            Layout.alignment: Qt.AlignVCenter
        }

        PlasmaComponents.Label {
            text: "P"
            font: root.activeFont
            color: Kirigami.Theme.textColor
            opacity: 0.75
            Layout.alignment: Qt.AlignVCenter
        }

        PlasmaComponents.Label {
            text: root.latencyValue
            font: root.activeFont
            color: Kirigami.Theme.textColor
            opacity: 0.9
            Layout.minimumWidth: Math.ceil(pingMetrics.advanceWidth) + 4
            Layout.preferredWidth: Math.ceil(pingMetrics.advanceWidth) + 4
            horizontalAlignment: Text.AlignRight
            Layout.alignment: Qt.AlignVCenter
            Layout.rightMargin: 10
        }

        // --- DOWNLOAD (D) tanpa batang ---
        PlasmaComponents.Label {
            text: "D"
            font: root.activeFont
            color: Kirigami.Theme.textColor
            opacity: 0.75
            Layout.alignment: Qt.AlignVCenter
        }

        PlasmaComponents.Label {
            text: root.downSpeed
            font: root.activeFont
            color: Kirigami.Theme.textColor
            opacity: 0.9
            Layout.minimumWidth: Math.ceil(speedMetrics.advanceWidth) + 4
            Layout.preferredWidth: Math.ceil(speedMetrics.advanceWidth) + 4
            horizontalAlignment: Text.AlignRight
            Layout.alignment: Qt.AlignVCenter
            Layout.rightMargin: 10
        }

        // --- UPLOAD (U) tanpa batang ---
        PlasmaComponents.Label {
            text: "U"
            font: root.activeFont
            color: Kirigami.Theme.textColor
            opacity: 0.75
            Layout.alignment: Qt.AlignVCenter
        }

        PlasmaComponents.Label {
            text: root.upSpeed
            font: root.activeFont
            color: Kirigami.Theme.textColor
            opacity: 0.9
            Layout.minimumWidth: Math.ceil(speedMetrics.advanceWidth) + 4
            Layout.preferredWidth: Math.ceil(speedMetrics.advanceWidth) + 4
            horizontalAlignment: Text.AlignRight
            Layout.alignment: Qt.AlignVCenter
            Layout.rightMargin: 4
        }
    }

    fullRepresentation: Item {
        implicitWidth: 160
        implicitHeight: 80

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 6

            RowLayout {
                spacing: 6
                Rectangle { width: 4; height: root.barHeight; color: root.pingBarColor }
                PlasmaComponents.Label { text: "Ping: " + root.latencyValue; font: root.activeFont }
            }
            PlasmaComponents.Label { text: "Download: " + root.downSpeed; font: root.activeFont }
            PlasmaComponents.Label { text: "Upload: " + root.upSpeed; font: root.activeFont }
        }
    }
}
