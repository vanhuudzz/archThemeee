pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services
import qs.utils
import qs.modules.bar.components
import qs.modules.bar.components.status
import qs.modules.bar.popouts as BarPopouts

RowLayout {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property BarPopouts.Wrapper popouts
    required property bool fullscreen

    readonly property HyprlandMonitor monitor: Hypr.monitorFor(screen)
    readonly property string activeWsAddress: monitor?.activeWorkspace?.address ?? ""
    readonly property int shownWs: Math.max(1, Config.bar.workspaces.shown)
    readonly property int groupOffset: Math.floor((Math.max(1, Number(activeWsAddress) || 1) - 1) / shownWs) * shownWs
    readonly property int pillHeight: Tokens.sizes.bar.innerWidth
    readonly property color statusColour: Colours.palette.m3secondary

    function statusEnabled(id: string): bool {
        const vals = root.Config.bar.statusIcons.values;
        for (let i = 0; i < vals.length; i++) {
            if (vals[i].id === id)
                return !!vals[i].enabled;
        }
        return false;
    }

    function wsOccupied(wsNum: int): bool {
        const addr = String(wsNum);
        const ws = Hypr.workspaces.values.find(w => w.address === addr);
        if (!ws)
            return false;
        return ws.toplevels.values.length > 0;
    }

    function closeTray(): void {}

    function checkPopout(x: real): void {
        const inItem = item => {
            if (!item || !item.visible || item.width <= 0)
                return false;
            const p = item.mapToItem(root, 0, 0);
            return x >= p.x && x <= p.x + item.width;
        };

        if (Config.bar.popouts.statusIcons && inItem(statusPill)) {
            const localX = mapToItem(statusRow, x, statusRow.height / 2).x;
            const icon = statusRow.childAt(localX, statusRow.height / 2);
            if (icon && icon.name) {
                popouts.currentName = icon.name;
                popouts.currentCenter = Qt.binding(() => icon.mapToItem(root, icon.implicitWidth / 2, 0).x);
                popouts.hasCurrent = true;
                return;
            }
        }

        if (Config.bar.popouts.tray && inItem(trayPill) && trayItems.count > 0) {
            const localX = mapToItem(trayRow, x, trayRow.height / 2).x;
            const idx = Math.max(0, Math.min(trayItems.count - 1, Math.floor((localX / Math.max(1, trayRow.width)) * trayItems.count)));
            const ti = trayItems.itemAt(idx);
            if (ti) {
                popouts.currentName = `traymenu${idx}`;
                popouts.currentCenter = Qt.binding(() => ti.mapToItem(root, ti.implicitWidth / 2, 0).x);
                popouts.hasCurrent = true;
                return;
            }
        }

        if (Config.bar.popouts.activeWindow && Config.bar.activeWindow.showOnHover && inItem(activeWinItem)) {
            popouts.currentName = "activewindow";
            popouts.currentCenter = activeWinItem.mapToItem(root, activeWinItem.width / 2, 0).x;
            popouts.hasCurrent = true;
            return;
        }

        popouts.hasCurrent = false;
    }

    function handleWheel(x: real, angleDelta: point): void {
        const p = wsPill.mapToItem(root, 0, 0);
        if (Config.bar.scrollActions.workspaces && x >= p.x && x <= p.x + wsPill.width) {
            const mon = Hypr.monitorFor(screen);
            if (!mon || angleDelta.y === 0)
                return;
            const specialWs = Hypr.specialWorkspaceFor(mon)?.address;
            if (specialWs)
                Hypr.toggleSpecial(specialWs);
            else if (mon.activeWorkspace && (angleDelta.y < 0 || mon.activeWorkspace.address !== "1"))
                Hypr.focusWorkspace(`r${angleDelta.y > 0 ? "-" : "+"}1`);
        } else if (x < width / 2 && Config.bar.scrollActions.volume) {
            if (angleDelta.y > 0)
                Audio.incrementVolume();
            else if (angleDelta.y < 0)
                Audio.decrementVolume();
        } else if (Config.bar.scrollActions.brightness) {
            const monitor = Brightness.getMonitorForScreen(screen);
            if (angleDelta.y > 0)
                monitor.setBrightness(monitor.brightness + GlobalConfig.services.brightnessIncrement);
            else if (angleDelta.y < 0)
                monitor.setBrightness(monitor.brightness - GlobalConfig.services.brightnessIncrement);
        }
    }

    spacing: Tokens.spacing.medium

    // Left padding
    Item {
        implicitWidth: Tokens.padding.medium
    }

    // OS Logo -> Launcher
    OsIcon {
        Layout.alignment: Qt.AlignVCenter
    }

    // Horizontal Workspaces pill
    StyledRect {
        id: wsPill

        Layout.alignment: Qt.AlignVCenter
        color: Colours.tPalette.m3surfaceContainer
        radius: Tokens.rounding.full
        implicitHeight: root.pillHeight
        implicitWidth: wsRow.implicitWidth + Tokens.padding.medium * 2

        Row {
            id: wsRow

            anchors.centerIn: parent
            spacing: Tokens.spacing.small

            Repeater {
                model: root.shownWs

                delegate: StyledRect {
                    id: wsItem

                    required property int index
                    readonly property int wsNum: root.groupOffset + index + 1
                    readonly property bool isActive: root.activeWsAddress === String(wsNum)
                    readonly property bool isOccupied: root.wsOccupied(wsNum)

                    anchors.verticalCenter: parent.verticalCenter
                    radius: Tokens.rounding.full
                    color: isActive
                        ? Colours.palette.m3primary
                        : (isOccupied ? Colours.palette.m3secondaryContainer : "transparent")
                    implicitWidth: isActive ? 28 : 20
                    implicitHeight: 20

                    Behavior on implicitWidth { Anim {} }

                    StateLayer {
                        color: wsItem.isActive ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        onClicked: Hypr.focusWorkspace(wsItem.wsNum)
                    }

                    StyledText {
                        anchors.centerIn: parent
                        text: String(wsItem.wsNum)
                        color: wsItem.isActive
                            ? Colours.palette.m3onPrimary
                            : (wsItem.isOccupied ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3outline)
                        font: Tokens.font.label.small
                    }
                }
            }
        }
    }

    // Horizontal Active Window
    Item {
        id: activeWinItem

        Layout.alignment: Qt.AlignVCenter
        Layout.maximumWidth: 260
        implicitWidth: Math.min(260, activeWinRow.implicitWidth + Tokens.padding.small * 2)
        implicitHeight: root.pillHeight

        RowLayout {
            id: activeWinRow

            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Tokens.spacing.small

            MaterialIcon {
                animate: true
                text: Icons.getAppCategoryIcon(Hypr.activeToplevel?.lastIpcObject.class, "desktop_windows")
                color: Colours.palette.m3primary
            }

            StyledText {
                Layout.fillWidth: true
                text: Hypr.activeToplevel?.title || Tr.trCtx("Desktop", "shown when no window is focused")
                color: Colours.palette.m3primary
                font: Tokens.font.body.small
                elide: Text.ElideRight
            }
        }
    }

    // Center spacer
    Item {
        Layout.fillWidth: true
    }

    // Horizontal Tray
    StyledRect {
        id: trayPill

        visible: trayItems.count > 0
        Layout.alignment: Qt.AlignVCenter
        color: Qt.alpha(Colours.tPalette.m3surfaceContainer, Config.bar.tray.background ? Colours.tPalette.m3surfaceContainer.a : 0)
        radius: Tokens.rounding.full
        implicitHeight: root.pillHeight
        implicitWidth: trayRow.implicitWidth + Tokens.padding.medium * 2

        Row {
            id: trayRow

            anchors.centerIn: parent
            spacing: Tokens.spacing.small

            Repeater {
                id: trayItems

                model: ScriptModel {
                    values: SystemTray.items.values.filter(i => i.status !== Status.Passive && !GlobalConfig.bar.tray.hiddenIcons.includes(i.id))
                }

                TrayItem {}
            }
        }
    }

    // Horizontal Clock pill
    StyledRect {
        Layout.alignment: Qt.AlignVCenter
        color: Qt.alpha(Colours.tPalette.m3surfaceContainer, Config.bar.clock.background ? Colours.tPalette.m3surfaceContainer.a : 0)
        radius: Tokens.rounding.full
        implicitHeight: root.pillHeight
        implicitWidth: clockRow.implicitWidth + Tokens.padding.large * 2

        RowLayout {
            id: clockRow

            anchors.centerIn: parent
            spacing: Tokens.spacing.small

            MaterialIcon {
                visible: Config.bar.clock.showIcon
                text: "calendar_month"
                color: Colours.palette.m3tertiary
            }

            StyledText {
                visible: Config.bar.clock.showDate
                text: Time.format("ddd d")
                color: Colours.palette.m3tertiary
                font: Tokens.font.body.small
            }

            StyledRect {
                visible: Config.bar.clock.showDate
                implicitWidth: 1
                implicitHeight: 14
                color: Colours.palette.m3outlineVariant
            }

            StyledText {
                text: Config.bar.clock.showSeconds
                    ? `${Time.hourStr}:${Time.minuteStr}:${Time.format("ss")}`
                    : `${Time.hourStr}:${Time.minuteStr}`
                color: Colours.palette.m3tertiary
                font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
            }
        }
    }

    // Horizontal Status Icons pill (Hotkeys, Audio, Network, Bluetooth, Battery, EN/VI)
    StyledRect {
        id: statusPill

        Layout.alignment: Qt.AlignVCenter
        color: Colours.tPalette.m3surfaceContainer
        radius: Tokens.rounding.full
        implicitHeight: root.pillHeight
        implicitWidth: statusRow.implicitWidth + Tokens.padding.large * 2

        RowLayout {
            id: statusRow

            anchors.centerIn: parent
            spacing: Tokens.spacing.medium

            // Hotkeys
            Item {
                property string name: "hotkeys"
                implicitWidth: hIcon.implicitWidth
                implicitHeight: hIcon.implicitHeight

                MaterialIcon {
                    id: hIcon
                    text: "keyboard"
                    color: root.statusColour
                    fontStyle: Tokens.font.icon.medium
                    fill: 1
                }
            }

            // Lock status
            Item {
                property string name: "lockstatus"
                visible: root.statusEnabled("lockStatus") && (Hypr.capsLock || Hypr.numLock)
                implicitWidth: lockIcon.implicitWidth
                implicitHeight: lockIcon.implicitHeight

                MaterialIcon {
                    id: lockIcon
                    text: Hypr.capsLock ? "keyboard_capslock" : "pin"
                    color: root.statusColour
                }
            }

            // Audio
            Item {
                property string name: "audio"
                visible: root.statusEnabled("audio")
                implicitWidth: aIcon.implicitWidth
                implicitHeight: aIcon.implicitHeight

                MaterialIcon {
                    id: aIcon
                    animate: true
                    text: Icons.getVolumeIcon(Audio.volume, Audio.muted)
                    color: root.statusColour
                    fontStyle: Tokens.font.icon.medium
                    fill: 1
                }
            }

            // Microphone
            Item {
                property string name: "audio"
                visible: root.statusEnabled("microphone")
                implicitWidth: mIcon.implicitWidth
                implicitHeight: mIcon.implicitHeight

                MaterialIcon {
                    id: mIcon
                    animate: true
                    text: Icons.getMicVolumeIcon(Audio.sourceVolume, Audio.sourceMuted)
                    color: root.statusColour
                    fontStyle: Tokens.font.icon.medium
                    fill: 1
                }
            }

            // Network
            Item {
                property string name: "network"
                visible: root.statusEnabled("network")
                implicitWidth: nIcon.implicitWidth
                implicitHeight: nIcon.implicitHeight

                MaterialIcon {
                    id: nIcon
                    animate: true
                    text: Nmcli.activeEthernet ? "cable" : Nmcli.active ? Icons.getNetworkIcon(Nmcli.active.strength ?? 0) : "wifi_off"
                    color: root.statusColour
                }
            }

            // Bluetooth
            Item {
                property string name: "bluetooth"
                visible: root.statusEnabled("bluetooth")
                implicitWidth: btIcon.implicitWidth
                implicitHeight: btIcon.implicitHeight

                MaterialIcon {
                    id: btIcon
                    animate: true
                    text: !Bluetooth.defaultAdapter?.enabled ? "bluetooth_disabled" : Bluetooth.devices.values.some(d => d.connected) ? "bluetooth_connected" : "bluetooth"
                    color: root.statusColour
                }
            }

            // Battery
            Item {
                property string name: "battery"
                visible: root.statusEnabled("battery")
                implicitWidth: batIcon.implicitWidth
                implicitHeight: batIcon.implicitHeight

                BatteryStatus {
                    id: batIcon
                    colour: root.statusColour
                }
            }

            // Vietnamese IME (EN / VI) right next to Battery
            Item {
                property string name: "ime"
                implicitWidth: imePillH.implicitWidth
                implicitHeight: imePillH.implicitHeight

                StyledRect {
                    id: imePillH

                    radius: Tokens.rounding.small
                    color: Ime.isVi ? Colours.palette.m3primary : "transparent"
                    implicitWidth: imeLabelH.implicitWidth + (Ime.isVi ? Tokens.padding.small : 2)
                    implicitHeight: imeLabelH.implicitHeight + (Ime.isVi ? 4 : 0)

                    StateLayer {
                        color: Ime.isVi ? Colours.palette.m3onPrimary : root.statusColour
                        onClicked: Ime.toggle()
                    }

                    StyledText {
                        id: imeLabelH
                        anchors.centerIn: parent
                        animate: true
                        text: Ime.shortLabel
                        color: Ime.isVi ? Colours.palette.m3onPrimary : root.statusColour
                        font: Tokens.font.mono.builders.small.weight(Font.Bold).build()
                    }
                }
            }
        }
    }

    // Power button
    Power {
        Layout.alignment: Qt.AlignVCenter
        screenState: root.screenState
    }

    // Right padding
    Item {
        implicitWidth: Tokens.padding.medium
    }
}
