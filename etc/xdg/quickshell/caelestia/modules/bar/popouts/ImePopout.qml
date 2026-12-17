pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    required property PopoutState popouts

    readonly property var bambooMethods: ["Telex", "VNI", "VIQR"]

    implicitWidth: 270
    implicitHeight: layout.implicitHeight + Tokens.padding.medium * 2

    ButtonGroup {
        id: imGroup
    }

    ColumnLayout {
        id: layout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.spacing.medium

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: "translate"
                color: Ime.isVi ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
                fontStyle: Tokens.font.icon.medium
                fill: 1
            }

            StyledText {
                Layout.fillWidth: true
                text: Tr.tr("Bộ gõ tiếng Việt")
                font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
            }

            StyledRect {
                color: Ime.isVi ? Colours.palette.m3primary : Colours.palette.m3secondaryContainer
                radius: Tokens.rounding.full
                implicitWidth: badgeText.implicitWidth + Tokens.padding.medium * 2
                implicitHeight: badgeText.implicitHeight + Tokens.padding.extraSmall * 2

                StyledText {
                    id: badgeText
                    anchors.centerIn: parent
                    text: Ime.shortLabel
                    color: Ime.isVi ? Colours.palette.m3onPrimary : Colours.palette.m3onSecondaryContainer
                    font: Tokens.font.label.small
                }
            }
        }

        // Input method selection
        StyledRadioButton {
            Layout.fillWidth: true
            ButtonGroup.group: imGroup
            checked: !Ime.isVi
            text: Tr.tr("English (US)")
            onClicked: Ime.setIm("keyboard-us")
        }

        StyledRadioButton {
            Layout.fillWidth: true
            ButtonGroup.group: imGroup
            checked: Ime.isVi
            text: Tr.tr("Tiếng Việt (Bamboo · %1)").arg(Ime.method)
            onClicked: Ime.setIm("bamboo")
        }

        // Vietnamese typing method (Telex / VNI / VIQR)
        StyledText {
            Layout.topMargin: Tokens.spacing.small
            text: Tr.tr("Kiểu gõ Bamboo")
            font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            Repeater {
                model: root.bambooMethods

                delegate: StyledRect {
                    id: methodBtn

                    required property string modelData
                    readonly property bool active: Ime.method === modelData

                    Layout.fillWidth: true
                    radius: Tokens.rounding.full
                    color: active ? Colours.palette.m3primary : Colours.tPalette.m3surfaceContainerHigh
                    implicitHeight: methodLabel.implicitHeight + Tokens.padding.small * 2

                    StateLayer {
                        color: methodBtn.active ? Colours.palette.m3onPrimary : Colours.palette.m3onSurfaceVariant
                        onClicked: Ime.setMethod(methodBtn.modelData)
                    }

                    StyledText {
                        id: methodLabel
                        anchors.centerIn: parent
                        text: methodBtn.modelData
                        color: methodBtn.active ? Colours.palette.m3onPrimary : Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.label.medium
                    }
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            text: Tr.tr("Phím tắt chuyển nhanh: Ctrl + Space")
            color: Colours.palette.m3outline
            font: Tokens.font.label.small
            wrapMode: Text.WordWrap
        }

        IconTextButton {
            Layout.fillWidth: true
            inactiveColour: Colours.palette.m3primaryContainer
            inactiveOnColour: Colours.palette.m3onPrimaryContainer
            verticalPadding: Tokens.padding.extraSmall
            text: Tr.tr("Cài đặt Fcitx5")
            icon: "settings"
            onClicked: {
                Ime.openConfig();
                root.popouts.hasCurrent = false;
            }
        }
    }
}
