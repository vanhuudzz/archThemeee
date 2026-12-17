pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import qs.components
import qs.services
import qs.utils
import qs.modules.bar.popouts as BarPopouts

Item {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property BarPopouts.Wrapper popouts
    required property bool fullscreen

    readonly property bool disabled: Quickshell.screens.length > 1 && Strings.testRegexList(Config.bar.excludedScreens, screen.name)

    readonly property int padding: Math.max(Tokens.padding.small, Config.border.thickness)
    readonly property int contentWidth: Tokens.sizes.bar.innerWidth + padding * 2
    readonly property int exclusiveZone: !disabled && (Config.bar.persistent || screenState.bar) ? contentWidth : Config.border.thickness
    readonly property bool shouldBeVisible: !fullscreen && !disabled && (Config.bar.persistent || screenState.bar || isHovered)
    property bool isHovered

    // Unified animated bar thickness (used as width when vertical, height when horizontal)
    property real barThickness: fullscreen ? 0 : Config.border.thickness
    readonly property int clampedWidth: Math.max(Config.border.minThickness, barThickness)

    function closeTray(): void {
        content.item?.closeTray();
    }

    function checkPopout(coord: real): void {
        content.item?.checkPopout(coord);
    }

    function handleWheel(coord: real, angleDelta: point): void {
        content.item?.handleWheel(coord, angleDelta);
    }

    clip: true
    visible: barThickness > Config.border.thickness
    implicitWidth: BarPosition.isVertical ? barThickness : 0
    implicitHeight: BarPosition.isHorizontal ? barThickness : 0

    states: State {
        name: "visible"
        when: root.shouldBeVisible

        PropertyChanges {
            root.barThickness: root.contentWidth
        }
    }

    transitions: [
        Transition {
            from: ""
            to: "visible"

            Anim {
                target: root
                property: "barThickness"
            }
        },
        Transition {
            from: "visible"
            to: ""

            Anim {
                target: root
                property: "barThickness"
                type: Anim.Emphasized
            }
        }
    ]

    Loader {
        id: content

        anchors.top: BarPosition.isBottom ? undefined : parent.top
        anchors.bottom: BarPosition.isTop ? undefined : parent.bottom
        anchors.left: BarPosition.isLeft ? undefined : parent.left
        anchors.right: BarPosition.isRight ? undefined : parent.right

        active: root.shouldBeVisible
        sourceComponent: BarPosition.isHorizontal ? horizontalComp : verticalComp

        Component {
            id: verticalComp

            Bar {
                width: root.contentWidth
                screen: root.screen
                screenState: root.screenState
                popouts: root.popouts
                fullscreen: root.fullscreen
            }
        }

        Component {
            id: horizontalComp

            HorizontalBar {
                height: root.contentWidth
                screen: root.screen
                screenState: root.screenState
                popouts: root.popouts
                fullscreen: root.fullscreen
            }
        }
    }
}
