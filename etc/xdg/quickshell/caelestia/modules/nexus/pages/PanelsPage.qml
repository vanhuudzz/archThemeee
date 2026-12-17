pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    readonly property var barPositions: [
        { id: "left", label: Tr.tr("Left"), icon: "arrow_back" },
        { id: "right", label: Tr.tr("Right"), icon: "arrow_forward" },
        { id: "top", label: Tr.tr("Top"), icon: "arrow_upward" },
        { id: "bottom", label: Tr.tr("Bottom"), icon: "arrow_downward" }
    ]

    title: Tr.tr("Panels")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        // Bar position quick setting right on Panels page
        SectionHeader {
            first: true
            text: Tr.tr("Bar position")
        }

        ConnectedRect {
            Layout.fillWidth: true
            first: true
            last: true
            implicitHeight: posCol.implicitHeight + Tokens.padding.medium * 2

            ColumnLayout {
                id: posCol

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: Tokens.padding.largeIncreased
                anchors.rightMargin: Tokens.padding.largeIncreased
                spacing: Tokens.spacing.small

                StyledText {
                    Layout.fillWidth: true
                    text: Tr.tr("Taskbar screen edge")
                    font: Tokens.font.body.small
                }

                StyledText {
                    Layout.fillWidth: true
                    text: Tr.tr("Move the bar to the left, right, top, or bottom edge")
                    color: Colours.palette.m3outline
                    font: Tokens.font.label.small
                }

                Flow {
                    Layout.fillWidth: true
                    Layout.topMargin: Tokens.spacing.extraSmall
                    spacing: Tokens.spacing.small

                    Repeater {
                        model: root.barPositions

                        delegate: IconTextButton {
                            required property var modelData

                            type: TextButton.Tonal
                            icon: modelData.icon
                            text: modelData.label
                            checked: BarPosition.position === modelData.id
                            internalChecked: checked
                            onClicked: BarPosition.setPosition(modelData.id)
                        }
                    }
                }
            }
        }

        SectionHeader {
            text: Tr.tr("Panels")
        }

        NavRow {
            first: true
            icon: "dashboard"
            text: Tr.tr("Dashboard")
            subtext: Config.dashboard.enabled ? Tr.trCtx("Enabled", "panel status") : Tr.trCtx("Disabled", "panel status")
            onClicked: root.nState.openSubPage(1)
        }

        NavRow {
            icon: "dock_to_bottom"
            text: Tr.tr("Taskbar (Bar)")
            subtext: `${BarPosition.position.toUpperCase()} · ` + (Config.bar.persistent ? Tr.tr("Always visible") : Config.bar.showOnHover ? Tr.tr("Reveal on hover") : Tr.tr("Reveal on drag"))
            onClicked: root.nState.openSubPage(2)
        }

        NavRow {
            icon: "apps"
            text: Tr.tr("Launcher")
            subtext: Config.launcher.enabled ? Tr.trCtx("Enabled", "panel status") : Tr.trCtx("Disabled", "panel status")
            onClicked: root.nState.openSubPage(3)
        }

        NavRow {
            icon: "dock_to_right"
            text: Tr.tr("Sidebar")
            subtext: Config.sidebar.enabled ? Tr.trCtx("Enabled", "panel status") : Tr.trCtx("Disabled", "panel status")
            onClicked: root.nState.openSubPage(4)
        }

        NavRow {
            icon: "construction"
            text: Tr.tr("Utilities")
            subtext: Config.utilities.enabled ? Tr.trCtx("Enabled", "panel status") : Tr.trCtx("Disabled", "panel status")
            onClicked: root.nState.openSubPage(5)
        }

        NavRow {
            last: true
            icon: "tune"
            text: Tr.tr("OSD")
            subtext: Config.osd.enabled ? Tr.trCtx("Enabled", "panel status") : Tr.trCtx("Disabled", "panel status")
            onClicked: root.nState.openSubPage(6)
        }
    }
}
