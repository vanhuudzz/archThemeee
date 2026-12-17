pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import qs.services
import qs.modules.bar as Bar

Region {
    id: root

    required property Bar.BarWrapper bar
    required property Panels panels
    required property var win

    readonly property real borderThickness: win.contentItem.Config.border.thickness
    readonly property real clampedThickness: win.contentItem.Config.border.clampedThickness

    readonly property real leftClamped: BarPosition.isLeft ? bar.clampedWidth : clampedThickness
    readonly property real rightClamped: BarPosition.isRight ? bar.clampedWidth : clampedThickness
    readonly property real topClamped: BarPosition.isTop ? bar.clampedWidth : clampedThickness
    readonly property real bottomClamped: BarPosition.isBottom ? bar.clampedWidth : clampedThickness

    x: leftClamped + win.dragMaskPadding
    y: topClamped + win.dragMaskPadding
    width: win.width - leftClamped - rightClamped - win.dragMaskPadding * 2
    height: win.height - topClamped - bottomClamped - win.dragMaskPadding * 2
    intersection: Intersection.Xor

    R {
        panel: root.panels.dashboard
        y: 0
        height: panel.height * (1 - root.panels.dashboard.offsetScale) + root.win.topEdge
    }

    R {
        panel: root.panels.launcher
        y: root.win.height - height
        height: panel.height * (1 - root.panels.launcher.offsetScale) + root.win.bottomEdge
    }

    R {
        id: sessionRegion

        panel: root.panels.sessionWrapper
        x: root.win.width - width
        width: panel.width * (1 - root.panels.session.offsetScale) + root.win.rightEdge + sidebarRegion.width
    }

    R {
        id: sidebarRegion

        panel: root.panels.sidebar
        x: root.win.width - width
        width: panel.width * (1 - root.panels.sidebar.offsetScale) + root.win.rightEdge
    }

    R {
        panel: root.panels.osdWrapper
        x: root.win.width - width
        width: panel.width * (1 - root.panels.osd.offsetScale) + root.win.rightEdge + sessionRegion.width
    }

    R {
        panel: root.panels.notifications
        y: 0
        height: panel.height + root.win.topEdge
    }

    R {
        panel: root.panels.utilities
        y: root.win.height - height
        height: panel.height * (1 - root.panels.utilities.offsetScale) + root.win.bottomEdge
    }

    R {
        panel: root.panels.popoutsWrapper
        width: BarPosition.isVertical ? panel.width * (1 - root.panels.popoutsWrapper.offsetScale) : panel.width
        height: BarPosition.isHorizontal ? panel.height * (1 - root.panels.popoutsWrapper.offsetScale) : panel.height
    }

    component R: Region {
        required property Item panel

        x: panel.x + root.win.leftEdge
        y: panel.y + root.win.topEdge
        width: panel.width
        height: panel.height
        intersection: Intersection.Subtract
    }
}
