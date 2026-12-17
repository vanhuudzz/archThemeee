pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
import qs.services
import qs.modules.bar.popouts // Need to import this module so the Wrapper type is the same as others

Item {
    id: root

    required property ShellScreen screen
    required property real borderThickness

    readonly property alias content: content
    property real offsetScale: content.isDetached || content.hasCurrent ? 0 : 1

    visible: width > 0 && height > 0
    clip: true

    implicitWidth: (BarPosition.isVertical || content.isDetached) ? content.implicitWidth * (1 - offsetScale) : content.implicitWidth
    implicitHeight: (BarPosition.isHorizontal && !content.isDetached) ? content.implicitHeight * (1 - offsetScale) : content.implicitHeight

    x: {
        if (content.isDetached)
            return (parent.width - content.nonAnimWidth) / 2;
        if (BarPosition.isLeft)
            return 0;
        if (BarPosition.isRight)
            return parent.width - width;

        const off = content.currentCenter - borderThickness - content.nonAnimWidth / 2;
        const diff = parent.width - Math.floor(off + content.nonAnimWidth);
        if (diff < 0)
            return Math.max(0, off + diff);
        return Math.max(off, 0);
    }

    y: {
        if (content.isDetached)
            return (parent.height - content.nonAnimHeight) / 2;
        if (BarPosition.isTop)
            return 0;
        if (BarPosition.isBottom)
            return parent.height - height;

        const off = content.currentCenter - borderThickness - content.nonAnimHeight / 2;
        const diff = parent.height - Math.floor(off + content.nonAnimHeight);
        if (diff < 0)
            return Math.max(0, off + diff);
        return Math.max(off, 0);
    }

    Behavior on offsetScale {
        Anim {}
    }

    Behavior on x {
        enabled: BarPosition.isVertical || root.offsetScale < 1

        Anim {
            duration: content.animLength
            easing: content.animCurve
        }
    }

    Behavior on y {
        enabled: BarPosition.isHorizontal || root.offsetScale < 1

        Anim {
            duration: content.animLength
            easing: content.animCurve
        }
    }

    Wrapper {
        id: content

        screen: root.screen
        offsetScale: root.offsetScale

        anchors.verticalCenter: (BarPosition.isVertical || content.isDetached) ? parent.verticalCenter : undefined
        anchors.horizontalCenter: (BarPosition.isHorizontal && !content.isDetached) ? parent.horizontalCenter : undefined

        anchors.left: (BarPosition.isLeft || content.isDetached) ? parent.left : undefined
        anchors.leftMargin: (BarPosition.isLeft && !content.isDetached) ? (-implicitWidth - 5) * root.offsetScale : 0

        anchors.right: (BarPosition.isRight && !content.isDetached) ? parent.right : undefined
        anchors.rightMargin: (BarPosition.isRight && !content.isDetached) ? (-implicitWidth - 5) * root.offsetScale : 0

        anchors.top: (BarPosition.isTop && !content.isDetached) ? parent.top : undefined
        anchors.topMargin: (BarPosition.isTop && !content.isDetached) ? (-implicitHeight - 5) * root.offsetScale : 0

        anchors.bottom: (BarPosition.isBottom && !content.isDetached) ? parent.bottom : undefined
        anchors.bottomMargin: (BarPosition.isBottom && !content.isDetached) ? (-implicitHeight - 5) * root.offsetScale : 0
    }
}
