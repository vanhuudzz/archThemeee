pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    readonly property string scriptPath: Quickshell.env("HOME") + "/.config/caelestia/display-manager.py"

    property string primaryName: ""
    property var monitors: []
    property string selectedName: ""
    property bool busy: false
    property string statusError: ""

    readonly property var selectedMonitor: {
        for (let i = 0; i < monitors.length; i++) {
            if (monitors[i].name === selectedName)
                return monitors[i];
        }
        return monitors.length > 0 ? monitors[0] : null;
    }

    readonly property int enabledCount: {
        let c = 0;
        for (let i = 0; i < monitors.length; i++) {
            if (!monitors[i].disabled)
                c++;
        }
        return c;
    }

    readonly property string currentDisplayMode: {
        if (monitors.length < 2)
            return "primary_only";
        const prim = monitors.find(m => m.isPrimary);
        const secs = monitors.filter(m => !m.isPrimary);
        const primActive = prim && !prim.disabled;
        const activeSecs = secs.filter(m => !m.disabled);
        if (primActive && activeSecs.length === 0)
            return "primary_only";
        if (!primActive && activeSecs.length > 0)
            return "secondary_only";
        if (primActive && activeSecs.length > 0) {
            const allMirrored = activeSecs.every(m => m.mirrorOf && m.mirrorOf !== "none");
            return allMirrored ? "mirror" : "extend";
        }
        return "";
    }

    readonly property var displayModeOptions: [
        { id: "primary_only", label: Tr.tr("Primary only"), icon: "laptop_mac" },
        { id: "secondary_only", label: Tr.tr("Secondary only"), icon: "monitor" },
        { id: "extend", label: Tr.tr("Extend"), icon: "view_column" },
        { id: "mirror", label: Tr.tr("Mirror"), icon: "content_copy" }
    ]

    readonly property list<MenuItem> scaleItems: [
        MenuItem { text: "75%"; value: 0.75 },
        MenuItem { text: "100%"; value: 1 },
        MenuItem { text: "125%"; value: 1.25 },
        MenuItem { text: "150%"; value: 1.5 },
        MenuItem { text: "175%"; value: 1.75 },
        MenuItem { text: "200%"; value: 2 }
    ]

    readonly property list<MenuItem> transformItems: [
        MenuItem { text: "0°"; value: 0 },
        MenuItem { text: "90°"; value: 1 },
        MenuItem { text: "180°"; value: 2 },
        MenuItem { text: "270°"; value: 3 }
    ]

    readonly property list<MenuItem> horizontalAlignItems: [
        MenuItem { text: Tr.tr("Top"); value: "start" },
        MenuItem { text: Tr.tr("Center"); value: "center" },
        MenuItem { text: Tr.tr("Bottom"); value: "end" }
    ]

    readonly property list<MenuItem> verticalAlignItems: [
        MenuItem { text: Tr.tr("Left"); value: "start" },
        MenuItem { text: Tr.tr("Center"); value: "center" },
        MenuItem { text: Tr.tr("Right"); value: "end" }
    ]

    readonly property var positionOptions: [
        { id: "left", label: Tr.tr("Left"), icon: "arrow_back" },
        { id: "right", label: Tr.tr("Right"), icon: "arrow_forward" },
        { id: "above", label: Tr.tr("Above"), icon: "arrow_upward" },
        { id: "below", label: Tr.tr("Below"), icon: "arrow_downward" },
        { id: "mirror", label: Tr.tr("Mirror"), icon: "content_copy" }
    ]

    function loadState(rawText: string): void {
        const trimmed = rawText.trim();
        if (!trimmed)
            return;
        try {
            const data = JSON.parse(trimmed);
            root.primaryName = data.primary || "";
            root.monitors = data.monitors || [];
            root.statusError = "";

            const exists = root.monitors.some(m => m.name === root.selectedName);
            if (!exists) {
                const ext = root.monitors.find(m => !m.isPrimary);
                root.selectedName = ext ? ext.name : (root.monitors.length > 0 ? root.monitors[0].name : "");
            }
        } catch (e) {
            root.statusError = String(e);
        }
    }

    function refresh(): void {
        if (listProc.running)
            return;
        listProc.running = true;
    }

    function applyChange(patch: var): void {
        if (!root.selectedMonitor || applyProc.running)
            return;
        const payload = Object.assign({
            target: root.selectedMonitor.name,
            primary: root.primaryName
        }, patch);
        root.busy = true;
        root.statusError = "";
        applyProc.command = ["python3", root.scriptPath, "apply", JSON.stringify(payload)];
        applyProc.running = true;
    }

    function applyDisplayMode(mode: string): void {
        if (applyProc.running || root.monitors.length < 2)
            return;
        if (mode === "primary_only" && root.primaryName) {
            root.selectedName = root.primaryName;
        } else if (mode === "secondary_only") {
            const sec = root.monitors.find(m => !m.isPrimary);
            if (sec)
                root.selectedName = sec.name;
        }
        const payload = {
            displayMode: mode,
            primary: root.primaryName
        };
        root.busy = true;
        root.statusError = "";
        applyProc.command = ["python3", root.scriptPath, "apply", JSON.stringify(payload)];
        applyProc.running = true;
    }

    function relativeLabel(mon: var): string {
        if (!mon)
            return "";
        if (mon.isPrimary)
            return mon.disabled ? Tr.tr("Primary · Disabled") : Tr.tr("Primary");
        if (mon.disabled)
            return Tr.tr("Disabled");
        const prim = root.monitors.find(m => m.isPrimary);
        if (prim && prim.disabled)
            return Tr.tr("Secondary only");
        switch (mon.relativePos) {
        case "left":
            return Tr.tr("Left of %1").arg(root.primaryName);
        case "right":
            return Tr.tr("Right of %1").arg(root.primaryName);
        case "above":
            return Tr.tr("Above %1").arg(root.primaryName);
        case "below":
            return Tr.tr("Below %1").arg(root.primaryName);
        case "mirror":
            return Tr.tr("Mirroring %1").arg(root.primaryName);
        default:
            return "";
        }
    }

    title: Tr.tr("Display")

    Component.onCompleted: refresh()

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Timer {
            id: hotplugDebounce
            interval: 400
            onTriggered: root.refresh()
        }

        Connections {
            target: Hypr.monitors
            function onValuesChanged(): void {
                hotplugDebounce.restart();
            }
        }

        Process {
            id: listProc
            command: ["python3", root.scriptPath, "list"]
            stdout: StdioCollector {
                onStreamFinished: root.loadState(text)
            }
            stderr: StdioCollector {
                onStreamFinished: {
                    if (text.trim())
                        root.statusError = text.trim();
                }
            }
        }

        Process {
            id: applyProc
            stdout: StdioCollector {
                onStreamFinished: {
                    root.busy = false;
                    root.loadState(text);
                }
            }
            stderr: StdioCollector {
                onStreamFinished: {
                    root.busy = false;
                    if (text.trim())
                        root.statusError = text.trim();
                }
            }
        }

        // Visual arrangement preview
        SectionHeader {
            first: true
            text: Tr.tr("Layout")
        }

        ConnectedRect {
            id: previewCard

            Layout.fillWidth: true
            first: true
            last: true
            implicitHeight: 220

            readonly property var activeMonitors: {
                const list = [];
                for (let i = 0; i < root.monitors.length; i++) {
                    const m = root.monitors[i];
                    if (!m.disabled)
                        list.push(m);
                }
                return list;
            }

            readonly property var bounds: {
                let minX = 0, minY = 0, maxX = 1366, maxY = 768;
                let first = true;
                for (let i = 0; i < activeMonitors.length; i++) {
                    const m = activeMonitors[i];
                    if (m.mirrorOf && m.mirrorOf !== "none")
                        continue;
                    const x0 = m.x;
                    const y0 = m.y;
                    const x1 = m.x + Math.max(1, m.logicalWidth);
                    const y1 = m.y + Math.max(1, m.logicalHeight);
                    if (first) {
                        minX = x0;
                        minY = y0;
                        maxX = x1;
                        maxY = y1;
                        first = false;
                    } else {
                        minX = Math.min(minX, x0);
                        minY = Math.min(minY, y0);
                        maxX = Math.max(maxX, x1);
                        maxY = Math.max(maxY, y1);
                    }
                }
                return {
                    minX: minX,
                    minY: minY,
                    width: Math.max(1, maxX - minX),
                    height: Math.max(1, maxY - minY)
                };
            }

            readonly property real pad: 24
            readonly property real availW: Math.max(1, width - pad * 2)
            readonly property real availH: Math.max(1, height - pad * 2)
            readonly property real fitScale: Math.min(availW / bounds.width, availH / bounds.height, 0.14)
            readonly property real originX: (width - bounds.width * fitScale) / 2 - bounds.minX * fitScale
            readonly property real originY: (height - bounds.height * fitScale) / 2 - bounds.minY * fitScale

            // Refresh button
            IconButton {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: Tokens.padding.small
                z: 10
                icon: "refresh"
                type: IconButton.Text
                onClicked: root.refresh()
            }

            Repeater {
                model: previewCard.activeMonitors

                delegate: StyledRect {
                    id: monBox

                    required property var modelData
                    required property int index

                    readonly property bool isSelected: modelData.name === root.selectedName
                    readonly property bool isMirrored: modelData.mirrorOf && modelData.mirrorOf !== "none"
                    readonly property var mirrorTarget: {
                        if (!isMirrored)
                            return null;
                        for (let i = 0; i < previewCard.activeMonitors.length; i++) {
                            if (previewCard.activeMonitors[i].name === modelData.mirrorOf)
                                return previewCard.activeMonitors[i];
                        }
                        return null;
                    }

                    x: Math.round(previewCard.originX + (isMirrored && mirrorTarget ? mirrorTarget.x : modelData.x) * previewCard.fitScale) + (isMirrored ? 10 : 2)
                    y: Math.round(previewCard.originY + (isMirrored && mirrorTarget ? mirrorTarget.y : modelData.y) * previewCard.fitScale) + (isMirrored ? 10 : 2)
                    width: Math.max(84, Math.round((isMirrored && mirrorTarget ? mirrorTarget.logicalWidth : modelData.logicalWidth) * previewCard.fitScale) - 4)
                    height: Math.max(54, Math.round((isMirrored && mirrorTarget ? mirrorTarget.logicalHeight : modelData.logicalHeight) * previewCard.fitScale) - 4)
                    z: isSelected ? 3 : (isMirrored ? 2 : 1)

                    radius: Tokens.rounding.medium
                    color: isSelected ? Colours.palette.m3primaryContainer : Colours.tPalette.m3surfaceContainerHighest
                    border.width: isSelected ? 2 : 1
                    border.color: isSelected ? Colours.palette.m3primary : Colours.palette.m3outlineVariant

                    Behavior on x { Anim {} }
                    Behavior on y { Anim {} }
                    Behavior on width { Anim {} }
                    Behavior on height { Anim {} }

                    // Primary bar indicator strip on left edge
                    StyledRect {
                        visible: monBox.modelData.isPrimary
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.margins: 4
                        width: 4
                        radius: 2
                        color: monBox.isSelected ? Colours.palette.m3primary : Colours.palette.m3outline
                    }

                    StateLayer {
                        onClicked: root.selectedName = monBox.modelData.name
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: parent.width - 16
                        spacing: 2

                        StyledText {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: monBox.modelData.name + (monBox.modelData.isPrimary ? " ★" : "")
                            color: monBox.isSelected ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSurface
                            font: Tokens.font.label.medium
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: monBox.isMirrored
                                ? Tr.tr("Mirror")
                                : `${monBox.modelData.width}×${monBox.modelData.height}`
                            color: monBox.isSelected ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.label.small
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }

        // Error banner if any
        ConnectedRect {
            visible: root.statusError.length > 0
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.small
            first: true
            last: true
            color: Colours.palette.m3errorContainer
            implicitHeight: errText.implicitHeight + Tokens.padding.medium * 2

            StyledText {
                id: errText
                anchors.fill: parent
                anchors.margins: Tokens.padding.medium
                text: root.statusError
                color: Colours.palette.m3onErrorContainer
                font: Tokens.font.body.small
                wrapMode: Text.WordWrap
            }
        }

        // Display mode quick switch (Primary only / Secondary only / Extend / Mirror)
        SectionHeader {
            visible: root.monitors.length > 1
            text: Tr.tr("Display mode")
        }

        ConnectedRect {
            visible: root.monitors.length > 1
            Layout.fillWidth: true
            first: true
            last: true
            implicitHeight: modeCol.implicitHeight + Tokens.padding.medium * 2

            ColumnLayout {
                id: modeCol

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: Tokens.padding.largeIncreased
                anchors.rightMargin: Tokens.padding.largeIncreased
                spacing: Tokens.spacing.small

                StyledText {
                    Layout.fillWidth: true
                    text: Tr.tr("Active screen output")
                    font: Tokens.font.body.small
                }

                StyledText {
                    Layout.fillWidth: true
                    text: Tr.tr("Use only primary (%1), only secondary, extend, or mirror").arg(root.primaryName)
                    color: Colours.palette.m3outline
                    font: Tokens.font.label.small
                }

                Flow {
                    Layout.fillWidth: true
                    Layout.topMargin: Tokens.spacing.extraSmall
                    spacing: Tokens.spacing.small

                    Repeater {
                        model: root.displayModeOptions

                        delegate: IconTextButton {
                            required property var modelData

                            type: TextButton.Tonal
                            icon: modelData.icon
                            text: modelData.label
                            disabled: root.busy
                            checked: root.currentDisplayMode === modelData.id
                            internalChecked: checked
                            onClicked: root.applyDisplayMode(modelData.id)
                        }
                    }
                }
            }
        }

        // Monitor list selector
        SectionHeader {
            text: Tr.tr("Displays")
        }

        Repeater {
            model: root.monitors

            delegate: RowButton {
                id: monRow

                required property var modelData
                required property int index

                readonly property bool isSelected: modelData.name === root.selectedName

                first: index === 0
                last: index === root.monitors.length - 1
                icon: modelData.name.startsWith("eDP") ? "laptop_mac" : "monitor"
                text: modelData.name + (modelData.model ? ` — ${modelData.model}` : "")
                subtext: `${root.relativeLabel(modelData)} · ${modelData.width}×${modelData.height} @ ${modelData.refreshRate} Hz`
                trailingIcon: isSelected ? "check_circle" : ""
                color: isSelected ? Colours.palette.m3secondaryContainer : Colours.tPalette.m3surfaceContainer
                onClicked: root.selectedName = modelData.name
            }
        }

        // Relative position controls (for external/secondary monitor)
        SectionHeader {
            visible: root.selectedMonitor !== null && !root.selectedMonitor.isPrimary
            text: root.selectedMonitor
                ? Tr.tr("Position of %1 relative to %2").arg(root.selectedMonitor.name).arg(root.primaryName)
                : ""
        }

        ConnectedRect {
            visible: root.selectedMonitor !== null && !root.selectedMonitor.isPrimary
            Layout.fillWidth: true
            first: true
            last: !alignRow.visible
            implicitHeight: posFlow.implicitHeight + Tokens.padding.medium * 2

            Flow {
                id: posFlow

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: Tokens.padding.largeIncreased
                spacing: Tokens.spacing.small

                Repeater {
                    model: root.positionOptions

                    delegate: IconTextButton {
                        required property var modelData

                        type: TextButton.Tonal
                        icon: modelData.icon
                        text: modelData.label
                        disabled: root.busy
                        checked: root.selectedMonitor !== null
                            && !root.selectedMonitor.disabled
                            && root.currentDisplayMode !== "secondary_only"
                            && root.selectedMonitor.relativePos === modelData.id
                        internalChecked: checked
                        onClicked: root.applyChange({
                            disabled: false,
                            relativePos: modelData.id
                        })
                    }
                }
            }
        }

        SelectRow {
            id: alignRow

            readonly property bool isHorizontal: root.selectedMonitor !== null
                && (root.selectedMonitor.relativePos === "left" || root.selectedMonitor.relativePos === "right")

            visible: root.selectedMonitor !== null
                && !root.selectedMonitor.isPrimary
                && !root.selectedMonitor.disabled
                && root.currentDisplayMode !== "secondary_only"
                && root.selectedMonitor.relativePos !== "mirror"
            last: true
            label: Tr.tr("Alignment")
            subtext: isHorizontal
                ? Tr.tr("Vertical alignment against %1").arg(root.primaryName)
                : Tr.tr("Horizontal alignment against %1").arg(root.primaryName)
            menuItems: isHorizontal ? root.horizontalAlignItems : root.verticalAlignItems
            active: menuItems.find(i => i.value === (root.selectedMonitor?.alignment ?? "start")) ?? menuItems[0]
            onSelected: item => root.applyChange({ alignment: item.value })
        }

        // Per-monitor settings
        SectionHeader {
            visible: root.selectedMonitor !== null
            text: root.selectedMonitor ? Tr.tr("%1 settings").arg(root.selectedMonitor.name) : ""
        }

        ToggleRow {
            visible: root.selectedMonitor !== null
            first: true
            text: Tr.tr("Enabled")
            subtext: root.selectedMonitor && root.selectedMonitor.disabled
                ? Tr.tr("Display output is turned off")
                : (root.enabledCount <= 1 ? Tr.tr("Cannot disable the only active display") : Tr.tr("Turn this display on or off"))
            checked: root.selectedMonitor !== null && !root.selectedMonitor.disabled
            disabled: root.busy || (!root.selectedMonitor?.disabled && root.enabledCount <= 1)
            onToggled: root.applyChange({ disabled: !checked })
        }

        SelectRow {
            visible: root.selectedMonitor !== null && !root.selectedMonitor.disabled
            label: Tr.tr("Resolution & refresh rate")
            subtext: Tr.tr("Output mode for %1").arg(root.selectedMonitor?.name ?? "")
            menuItems: modeItems.instances
            active: modeItems.instances.find(i => i.modelData === root.selectedMonitor?.currentMode) ?? null
            fallbackText: root.selectedMonitor?.currentMode ?? "preferred"
            onSelected: item => root.applyChange({ mode: item.modelData })

            Variants {
                id: modeItems

                model: root.selectedMonitor?.availableModes ?? []

                MenuItem {
                    required property string modelData

                    text: modelData.replace("@", " · ") + " Hz"
                }
            }
        }

        SelectRow {
            visible: root.selectedMonitor !== null && !root.selectedMonitor.disabled
            label: Tr.tr("Scale")
            subtext: Tr.tr("UI scaling factor")
            menuItems: root.scaleItems
            active: root.scaleItems.find(i => Math.abs(i.value - (root.selectedMonitor?.scale ?? 1)) < 0.05) ?? null
            fallbackText: root.selectedMonitor ? `${Math.round(root.selectedMonitor.scale * 100)}%` : "100%"
            onSelected: item => root.applyChange({ scale: item.value })
        }

        SelectRow {
            visible: root.selectedMonitor !== null && !root.selectedMonitor.disabled
            label: Tr.tr("Rotation")
            subtext: Tr.tr("Screen orientation")
            menuOnTop: true
            menuItems: root.transformItems
            active: root.transformItems.find(i => i.value === (root.selectedMonitor?.transform ?? 0)) ?? root.transformItems[0]
            onSelected: item => root.applyChange({ transform: item.value })
        }

        InfoRow {
            visible: root.selectedMonitor !== null
            last: true
            icon: "info"
            label: Tr.tr("Coordinates")
            subtext: root.selectedMonitor?.description ?? ""
            value: root.selectedMonitor
                ? (root.selectedMonitor.disabled ? Tr.tr("Off") : `${root.selectedMonitor.x}×${root.selectedMonitor.y}`)
                : ""
        }
    }
}
