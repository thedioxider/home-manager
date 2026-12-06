pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.state
import qs.widgets
import qs.widgets.util

PanelWindow {
    id: statusBar

    readonly property int barWidth: 48
    readonly property int cornerRadius: 24
    readonly property int itemMargins: 6
    readonly property int capsuleFrame: itemMargins
    readonly property HyprlandMonitor hyprMonitor: Hyprland.monitorFor(screen)

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "status-bar"

    anchors {
        left: true
        top: true
        right: true
        bottom: true
    }

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region {
        Region {
            item: functionalBarContent
        }
        Region {
            item: supportBarContent
        }
        Region {
            item: workspacesWidget.hoverArea
        }
        Region {
            item: trayWidget.hoverArea
        }
        Region {
            item: connectivityList.hoverArea
        }
    }

    component StatusGlyphItem: Text {
        font.family: Theme.fonts.symbols
        font.pixelSize: (statusBar.barWidth - 2 * statusBar.itemMargins) / 2
        color: Theme.palette.onBackground
    }

    component StatusTextItem: MarqueeText {
        id: marqueeText
        property string text
        backgroundColor: Theme.palette.backgroundAlt
        delegate: Text {
            text: marqueeText.text
            font.family: Theme.fonts.text
            font.pixelSize: 14
            color: Theme.palette.onBackground
        }
    }

    component ClockPieceItem: Text {
        required property string format
        text: Qt.formatTime(clock.date, format)
        fontSizeMode: Text.HorizontalFit
        font.pixelSize: statusBar.barWidth
        height: implicitWidth / 2
        anchors {
            left: clockWidget.left
            right: clockWidget.right
        }
        font.family: Theme.fonts.text
        font.bold: true
        color: Theme.palette.onBackground
    }

    PwObjectTracker {
        objects: Pipewire.defaultAudioSink ? [Pipewire.defaultAudioSink] : []
    }

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    QtObject {
        id: keyboardLayout

        property string name: ""
        readonly property string shortName: shortLayoutName(name)

        function shortLayoutName(layout) {
            const lower = layout.toLowerCase();
            if (lower.includes("russian") || lower === "ru")
                return "ru";
            if (lower.includes("english") || lower.includes("us"))
                return "en";
            return layout ? layout.substring(0, 2).toUpperCase() : "--";
        }

        function updateFromDevicesJson(json) {
            const devices = JSON.parse(json);
            const keyboards = devices.keyboards || [];
            const keyboard = keyboards.find(kbd => kbd.main) || keyboards[0];
            if (keyboard && keyboard.active_keymap)
                name = keyboard.active_keymap;
        }

        function updateFromActiveLayoutEvent(data) {
            const keyboardSeparator = data.indexOf(",");
            if (keyboardSeparator === -1)
                return;

            const beforeParenthesis = data.includes("(") ? data.substring(0, data.lastIndexOf("(")) : data;
            const layoutSeparator = beforeParenthesis.lastIndexOf(",");
            if (layoutSeparator === -1)
                return;

            name = data.substring(layoutSeparator + 1).trim();
        }
    }

    Process {
        id: keyboardLayoutInit
        running: true
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    keyboardLayout.updateFromDevicesJson(text);
                } catch (e) {
                    console.warn(`Failed to read keyboard layout: ${e}`);
                }
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout")
                keyboardLayout.updateFromActiveLayoutEvent(event.data);
        }
    }

    BarBackground {
        id: barBg
        anchors.fill: parent
        barWidth: statusBar.barWidth
        radius: statusBar.cornerRadius
        color: Theme.palette.background
    }

    ColumnLayout {
        id: functionalBarContent
        anchors {
            left: parent.left
            top: parent.top
            bottom: parent.bottom
        }
        width: statusBar.barWidth
        spacing: 0

        Column {
            id: clockWidget
            Layout.fillWidth: true
            Layout.margins: statusBar.itemMargins * 1.2
            ClockPieceItem {
                format: "HH"
            }
            ClockPieceItem {
                format: "mm"
            }
            ClockPieceItem {
                format: "ss"
                opacity: 0.3
            }
        }

        StatusCapsule {
            id: workspacesWidget
            Layout.fillWidth: true
            Layout.margins: statusBar.itemMargins
            frame: statusBar.capsuleFrame
            barEdge: statusBar.barWidth - x
            pointer: workspacesWidgetProxy
            drawerOpen: false

            // When workspaces' ids are changed, Quickshell becomes desynced with
            // actual workspace list and needs manual refresh
            Connections {
                target: Hyprland

                function onRawEvent(event) {
                    if (event.name == "changeworkspaceid") {
                        workspaceRefresh.restart();
                    }
                }
            }

            Timer {
                id: workspaceRefresh
                interval: 100
                repeat: false

                onTriggered: {
                    Hyprland.refreshWorkspaces();
                    Hyprland.refreshMonitors();
                    Hyprland.refreshToplevels();
                }
            }

            Instantiator {
                id: workspaces
                model: Hyprland.workspaces.values.filter(ws => ws.monitor == statusBar.hyprMonitor && ws.id > 0)
                delegate: StatusCapsuleItem {
                    id: workspaceItem
                    required property HyprlandWorkspace modelData
                    glyph: StatusGlyphItem {
                        text: "\uf362"
                        font.family: Theme.fonts.text
                        font.bold: true
                        font.pixelSize: statusBar.barWidth / 2
                        color: (workspaceItem.modelData && workspaceItem.modelData.active) ? Theme.palette.surface : Theme.palette.onBackground
                    }
                    content: StatusTextItem {
                        // text: workspaceItem.modelData && workspaceItem.modelData.toplevels.values.map(tl => tl.title).join(", ")
                        text: ""
                    }
                    action: (modelData && modelData.active) ? null : () => modelData.activate()
                }
            }
            entries: {
                let arr = [];
                for (let i = 0; i < workspaces.count; ++i)
                    arr.push(workspaces.objectAt(i));
                return arr;
            }
        }

        ClippingRectangle {
            id: windowTitle
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 6
            radius: width / 2
            color: activeWindow !== null ? Theme.palette.backgroundAlt : "transparent"

            readonly property HyprlandToplevel activeWindow: (Hyprland.activeToplevel && Hyprland.activeToplevel.workspace && Hyprland.activeToplevel.workspace.active && Hyprland.activeToplevel.monitor == statusBar.hyprMonitor) ? Hyprland.activeToplevel : null

            Item {
                visible: windowTitle.activeWindow !== null
                y: windowTitle.height
                transform: Rotation {
                    angle: -90
                }
                width: windowTitle.height
                height: windowTitle.width

                MarqueeText {
                    id: windowTitleMarquee

                    overflows: textWidth + 2 * padding > parent.width
                    width: overflows ? parent.width : textWidth
                    height: parent.height - 2 * statusBar.itemMargins
                    anchors.centerIn: parent

                    backgroundColor: Theme.palette.backgroundAlt
                    delegate: Text {
                        text: windowTitle.activeWindow && windowTitle.activeWindow.title
                        font.family: Theme.fonts.text
                        font.pixelSize: statusBar.barWidth
                        fontSizeMode: Text.VerticalFit
                        width: contentWidth
                        height: windowTitleMarquee.height
                        color: Theme.palette.onBackground
                    }

                    padding: windowTitle.radius
                    gap: windowTitle.radius + 16
                }
            }
        }

        StatusCapsule {
            id: connectivityList
            Layout.fillWidth: true
            Layout.margins: statusBar.itemMargins
            frame: statusBar.capsuleFrame
            barEdge: statusBar.barWidth - x
            pointer: connectivityListProxy

            entries: [
                StatusCapsuleItem {
                    id: netItem
                    readonly property var _net: {
                        let devs = Networking.devices.values;
                        for (var i = 0; i < devs.length; i++) {
                            let net = devs[i].networks.values.find(net => net.connected);
                            if (net)
                                return net;
                        }
                        return null;
                    }
                    glyph: StatusGlyphItem {
                        text: netItem._net ? "\u{f0928}" : "\u{f092d}"
                    }
                    content: StatusTextItem {
                        text: netItem._net ? netItem._net.name : "Disconnected"
                    }
                    action: () => Quickshell.execDetached(["kitty", "nmtui"])
                },
                StatusCapsuleItem {
                    id: btItem
                    readonly property bool _btOn: Bluetooth.defaultAdapter ? Bluetooth.defaultAdapter.enabled : false
                    readonly property var _connectedDevList: (Bluetooth.devices ? Bluetooth.devices.values : []).filter(dev => dev.connected)
                    property int _devIdx: 0
                    property Timer _devIdxCycle: Timer {
                        interval: 15000
                        repeat: true
                        running: btItem._btOn && btItem._connectedDevList.length > 1
                        onTriggered: btItem._devIdx = (btItem._devIdx + 1) % btItem._connectedDevList.length
                    }
                    readonly property var _connectedDev: _connectedDevList.length > 0 ? _connectedDevList[_devIdx % _connectedDevList.length] : null
                    glyph: StatusGlyphItem {
                        text: btItem._btOn ? (btItem._connectedDev ? "\u{f00b1}" : "\u{f00af}") : "\u{f00b2}"
                    }
                    content: StatusTextItem {
                        text: btItem._btOn ? (btItem._connectedDev ? (btItem._connectedDev.batteryAvailable ? "[" + Math.round(btItem._connectedDev.battery * 100) + "%] " : "") + btItem._connectedDev.name : "On") : "Off"
                    }
                    action: () => Quickshell.execDetached(["blueman-manager"])
                },
                StatusCapsuleItem {
                    id: volItem
                    readonly property var _sink: Pipewire.defaultAudioSink
                    readonly property bool _muted: _sink && _sink.audio ? _sink.audio.muted : false
                    readonly property int _vol: _sink && _sink.audio ? Math.round(_sink.audio.volume * 100) : 0
                    glyph: StatusGlyphItem {
                        text: volItem._muted ? "\u{f075f}" : volItem._vol > 66 ? "\u{f057e}" : volItem._vol > 0 ? "\u{f0580}" : "\u{f057f}"
                    }
                    content: StatusTextItem {
                        text: volItem._muted ? "Muted" : volItem._vol + "%"
                    }
                    action: () => Quickshell.execDetached(["kitty", "pulsemixer"])
                },
                StatusCapsuleItem {
                    id: batItem
                    readonly property var _bat: UPower.displayDevice
                    readonly property bool _ready: _bat.ready
                    readonly property bool _charging: _ready && (_bat.state === UPowerDeviceState.Charging || _bat.state === UPowerDeviceState.FullyCharged)
                    readonly property int _pct: _ready ? Math.round(_bat.percentage * 100) : 0
                    glyph: StatusGlyphItem {
                        text: !batItem._ready ? "\u{f0091}" : batItem._charging ? "\u{f0084}" : batItem._pct > 90 ? "\u{f0079}" : batItem._pct > 80 ? "\u{f0082}" : batItem._pct > 70 ? "\u{f0081}" : batItem._pct > 60 ? "\u{f0080}" : batItem._pct > 50 ? "\u{f007f}" : batItem._pct > 40 ? "\u{f007e}" : batItem._pct > 30 ? "\u{f007d}" : batItem._pct > 20 ? "\u{f007c}" : batItem._pct > 10 ? "\u{f007b}" : "\u{f007a}"
                    }
                    content: StatusTextItem {
                        text: batItem._ready ? batItem._pct + "%" : "N/A"
                    }
                }
            ]
        }

        RippleButton {
            Layout.fillWidth: true
            Layout.margins: statusBar.itemMargins
            implicitHeight: width
            radius: width / 2
            color: Theme.palette.backgroundAlt
            rippleColor: Theme.palette.surface
            onClicked: PowerMenuState.open(statusBar.screen)

            StatusGlyphItem {
                anchors.centerIn: parent
                text: "\uf313"
                color: Theme.palette.onBackground
            }
        }
    }

    ColumnLayout {
        id: supportBarContent
        anchors {
            right: parent.right
            top: parent.top
            bottom: parent.bottom
        }
        width: statusBar.barWidth
        spacing: 0

        Item {
            Layout.fillHeight: true
        }

        StatusCapsule {
            id: trayWidget
            Layout.fillWidth: true
            Layout.margins: statusBar.itemMargins
            frame: statusBar.capsuleFrame
            edge: Qt.RightEdge
            barEdge: statusBar.barWidth - x
            pointer: trayWidgetProxy

            Instantiator {
                id: trayItems
                model: SystemTray.items
                delegate: StatusCapsuleItem {
                    id: trayItem
                    required property SystemTrayItem modelData
                    glyph: IconImage {
                        source: trayItem.modelData.icon
                        implicitSize: trayWidget.width - 2 * statusBar.itemMargins
                    }
                    content: StatusTextItem {
                        text: trayItem.modelData.title
                    }
                    action: () => trayItem.modelData.activate()
                    secondaryAction: pos => trayItem.modelData.display(statusBar, pos.x, pos.y)
                    tertiaryAction: () => trayItem.modelData.secondaryActivate()
                }
            }
            entries: {
                let arr = [];
                for (let i = 0; i < trayItems.count; ++i)
                    arr.push(trayItems.objectAt(i));
                return arr;
            }
        }

        RippleButton {
            Layout.fillWidth: true
            Layout.margins: statusBar.itemMargins
            implicitHeight: width
            radius: width / 2
            color: Theme.palette.backgroundAlt
            rippleColor: Theme.palette.surface
            onClicked: () => {
                Quickshell.execDetached(["hyprctl", "eval", `
                    local key = "decoration.blur.variant"
                    local current = hl.get_config(key)
                    if current ~= 3 then
                        originalBlurVariant = current
                        hl.config({ [key] = 'drops' })
                    elseif originalBlurVariant ~= nil then
                        hl.config({ [key] = originalBlurVariant })
                        originalBlurVariant = nil
                    end
                `]);
            }

            StatusGlyphItem {
                anchors.centerIn: parent
                text: "\ue34a"
                color: Theme.palette.onBackground
            }
        }

        RippleButton {
            Layout.fillWidth: true
            Layout.margins: statusBar.itemMargins
            implicitHeight: width
            radius: width / 2
            color: Theme.palette.backgroundAlt
            rippleColor: Theme.palette.surface
            onClicked: () => Quickshell.execDetached(["kitty", "hyprmoncfg"])

            StatusGlyphItem {
                anchors.centerIn: parent
                text: "\udb80\udf79"
                color: Theme.palette.onBackground
            }
        }

        StatusCapsule {
            id: keyboardLayoutWidget
            Layout.fillWidth: true
            Layout.margins: statusBar.itemMargins
            frame: statusBar.capsuleFrame
            barEdge: statusBar.barWidth - x
            pointer: null
            drawerOpen: false

            entries: [
                StatusCapsuleItem {
                    glyph: StatusGlyphItem {
                        text: keyboardLayout.shortName
                        font.family: Theme.fonts.text
                        font.pixelSize: statusBar.barWidth
                        fontSizeMode: Text.Fit
                        width: keyboardLayoutWidget.width - 2 * statusBar.itemMargins
                        height: keyboardLayoutWidget.width - 2 * statusBar.itemMargins
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    content: StatusTextItem {
                        text: ""
                    }
                }
            ]
        }
    }

    // Pointer proxies, aren't cropped by parents
    PointerProxy {
        id: workspacesWidgetProxy
        target: workspacesWidget.hoverArea
    }
    PointerProxy {
        id: trayWidgetProxy
        target: trayWidget.hoverArea
    }
    PointerProxy {
        id: connectivityListProxy
        target: connectivityList.hoverArea
    }
    PointerProxy {
        id: levelListProxy
        target: levelList.hoverArea
    }

    // Separate exclusion zones, since the bar's window is full-screen
    PanelWindow {
        screen: statusBar.screen

        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "status-bar-exclusion"

        anchors {
            left: true
            top: true
            bottom: true
        }

        implicitWidth: 1
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: statusBar.barWidth
        mask: Region {}
    }

    PanelWindow {
        screen: statusBar.screen

        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "status-bar-exclusion"

        anchors {
            right: true
            top: true
            bottom: true
        }

        implicitWidth: 1
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: statusBar.barWidth
        mask: Region {}
    }
}
