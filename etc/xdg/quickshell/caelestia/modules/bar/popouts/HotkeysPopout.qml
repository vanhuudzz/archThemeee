pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.containers
import qs.components.controls
import qs.services

Item {
    id: root

    required property PopoutState popouts

    readonly property string scriptPath: Quickshell.env("HOME") + "/.config/caelestia/hotkeys-list.py"

    property var categories: ["All"]
    property var allEntries: []
    property string selectedCategory: "All"
    property string searchQuery: ""

    readonly property var filteredEntries: {
        const q = searchQuery.trim().toLowerCase();
        const cat = selectedCategory;
        const out = [];
        for (let i = 0; i < allEntries.length; i++) {
            const e = allEntries[i];
            if (cat !== "All" && e.category !== cat)
                continue;
            if (q.length > 0) {
                const comboText = e.combos.map(c => c.join(" + ")).join(" ").toLowerCase();
                const hay = (e.label + " " + e.category + " " + comboText).toLowerCase();
                if (hay.indexOf(q) === -1)
                    continue;
            }
            out.push(e);
        }
        return out;
    }

    function loadData(rawText: string): void {
        const trimmed = rawText.trim();
        if (!trimmed)
            return;
        try {
            const data = JSON.parse(trimmed);
            root.categories = data.categories || ["All"];
            root.allEntries = data.entries || [];
        } catch (e) {
            console.warn("HotkeysPopout parse error:", e);
        }
    }

    function refresh(): void {
        if (!listProc.running)
            listProc.running = true;
    }

    implicitWidth: 420
    implicitHeight: 480

    Component.onCompleted: refresh()

    Connections {
        target: Hypr
        function onConfigReloaded(): void {
            root.refresh();
        }
    }

    Process {
        id: listProc
        command: ["python3", root.scriptPath]
        stdout: StdioCollector {
            onStreamFinished: root.loadData(text)
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Tokens.spacing.small

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: "keyboard"
                color: Colours.palette.m3primary
                fontStyle: Tokens.font.icon.medium
                fill: 1
            }

            StyledText {
                Layout.fillWidth: true
                text: Tr.tr("Hyprland Hotkeys")
                font: Tokens.font.title.small
                elide: Text.ElideRight
            }

            StyledRect {
                color: Colours.palette.m3secondaryContainer
                radius: Tokens.rounding.full
                implicitWidth: countText.implicitWidth + Tokens.padding.medium * 2
                implicitHeight: countText.implicitHeight + Tokens.padding.extraSmall * 2

                StyledText {
                    id: countText
                    anchors.centerIn: parent
                    text: String(root.filteredEntries.length)
                    color: Colours.palette.m3onSecondaryContainer
                    font: Tokens.font.label.small
                }
            }

            IconButton {
                icon: "refresh"
                type: IconButton.Text
                onClicked: root.refresh()
            }
        }

        // Search input
        SearchBar {
            id: searchBar

            Layout.fillWidth: true
            topPadding: Tokens.padding.small
            bottomPadding: Tokens.padding.small
            placeholderText: Tr.tr("Search hotkeys...")
            onTextChanged: root.searchQuery = text
        }

        // Category chips
        Flow {
            Layout.fillWidth: true
            spacing: Tokens.spacing.extraSmall

            Repeater {
                model: root.categories

                delegate: StyledRect {
                    id: chip

                    required property string modelData
                    readonly property bool active: root.selectedCategory === modelData

                    radius: Tokens.rounding.full
                    color: active ? Colours.palette.m3primary : Colours.tPalette.m3surfaceContainerHigh
                    implicitWidth: chipText.implicitWidth + Tokens.padding.medium * 2
                    implicitHeight: chipText.implicitHeight + Tokens.padding.extraSmall * 2

                    StateLayer {
                        color: chip.active ? Colours.palette.m3onPrimary : Colours.palette.m3onSurfaceVariant
                        onClicked: root.selectedCategory = chip.modelData
                    }

                    StyledText {
                        id: chipText
                        anchors.centerIn: parent
                        text: chip.modelData
                        color: chip.active ? Colours.palette.m3onPrimary : Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.label.small
                    }
                }
            }
        }

        // Hotkeys list
        StyledListView {
            id: listView

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: Tokens.spacing.extraSmall / 2
            model: root.filteredEntries

            ScrollBar.vertical: StyledScrollBar {
                flickable: listView
            }

            delegate: StyledRect {
                id: rowItem

                required property var modelData
                required property int index

                width: listView.width
                implicitHeight: rowLayout.implicitHeight + Tokens.padding.small * 2
                radius: Tokens.rounding.small
                color: index % 2 === 0 ? Colours.tPalette.m3surfaceContainer : Colours.tPalette.m3surfaceContainerLow

                RowLayout {
                    id: rowLayout

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Tokens.padding.medium
                    anchors.rightMargin: Tokens.padding.medium
                    spacing: Tokens.spacing.small

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        StyledText {
                            Layout.fillWidth: true
                            text: rowItem.modelData.label
                            font: Tokens.font.body.small
                            elide: Text.ElideRight
                        }

                        StyledText {
                            visible: root.selectedCategory === "All"
                            text: rowItem.modelData.category
                            color: Colours.palette.m3outline
                            font: Tokens.font.label.small
                        }
                    }

                    // Keycap combo (primary combo; if multiple, compactly show first + indicator or 2nd on hover)
                    Row {
                        id: keyRow

                        Layout.alignment: Qt.AlignVCenter
                        spacing: 3

                        Repeater {
                            model: rowItem.modelData.combos.length > 0 ? rowItem.modelData.combos[0] : []

                            delegate: Row {
                                id: keyPart

                                required property string modelData
                                required property int index

                                spacing: 3

                                StyledText {
                                    visible: keyPart.index > 0
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "+"
                                    color: Colours.palette.m3outline
                                    font: Tokens.font.label.small
                                }

                                StyledRect {
                                    color: Colours.tPalette.m3surfaceContainerHighest
                                    border.width: 1
                                    border.color: Colours.palette.m3outlineVariant
                                    radius: Tokens.rounding.extraSmall
                                    implicitWidth: keyLabel.implicitWidth + Tokens.padding.small * 1.4
                                    implicitHeight: keyLabel.implicitHeight + 4

                                    StyledText {
                                        id: keyLabel
                                        anchors.centerIn: parent
                                        text: keyPart.modelData
                                        color: Colours.palette.m3onSurface
                                        font: Tokens.font.mono.small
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
