pragma Singleton

import QtQuick
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services
import qs.modules.nexus

Singleton {
    id: root

    function activeScreen(): ShellScreen {
        const monName = Hypr.focusedMonitor?.name;
        if (monName) {
            const match = Quickshell.screens.find(s => s.name === monName);
            if (match)
                return match;
        }
        return Quickshell.screens[0];
    }

    function create(parent: Item, props: var): void {
        const p = Object.assign({
            targetScreen: activeScreen()
        }, props ?? {});
        nexusComp.createObject(parent ?? dummy, p);
    }

    QtObject {
        id: dummy
    }

    Component {
        id: nexusComp

        FloatingWindow {
            id: win

            property ShellScreen targetScreen: root.activeScreen()

            screen: targetScreen
            color: Colours.tPalette.m3surface
            surfaceFormat.opaque: false

            onVisibleChanged: {
                if (!visible)
                    destroy();
            }

            implicitWidth: nexus.implicitWidth
            implicitHeight: nexus.implicitHeight

            minimumSize.width: Math.min(contentItem.Tokens.sizes.nexus.minWidth, Math.round(targetScreen.width * 0.65))
            minimumSize.height: Math.min(contentItem.Tokens.sizes.nexus.minHeight, Math.round(targetScreen.height * 0.65))

            contentItem.Config.screen: targetScreen.name
            contentItem.Tokens.screen: targetScreen.name

            title: Tr.tr("HuuArch — %1").arg(PageRegistry.pages[nexus.nState.currentPageIdx].label)

            Nexus {
                id: nexus

                anchors.fill: parent
                nState.screen: win.targetScreen
                nState.isWindow: true
                onClose: win.destroy()
            }

            Behavior on color {
                CAnim {}
            }
        }
    }
}
