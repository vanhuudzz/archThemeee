pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string statePath: Quickshell.env("HOME") + "/.config/caelestia/bar-position.json"

    // "left" | "right" | "top" | "bottom"
    property string position: "left"

    readonly property bool isHorizontal: position === "top" || position === "bottom"
    readonly property bool isVertical: !isHorizontal
    readonly property bool isLeft: position === "left"
    readonly property bool isRight: position === "right"
    readonly property bool isTop: position === "top"
    readonly property bool isBottom: position === "bottom"

    function setPosition(pos: string): void {
        if (!["left", "right", "top", "bottom"].includes(pos))
            return;
        if (root.position === pos)
            return;
        root.position = pos;
        saveProc.command = [
            "python3", "-c",
            "import json, pathlib, sys; p = pathlib.Path(sys.argv[1]); p.parent.mkdir(parents=True, exist_ok=True); p.write_text(json.dumps({'position': sys.argv[2]}, indent=2) + '\\n')",
            root.statePath,
            pos
        ];
        saveProc.running = true;
    }

    FileView {
        id: stateFile

        path: root.statePath
        onLoaded: {
            try {
                const data = JSON.parse(text());
                if (["left", "right", "top", "bottom"].includes(data.position))
                    root.position = data.position;
            } catch (e) {}
        }
    }

    Process {
        id: saveProc
    }

    IpcHandler {
        target: "barpos"

        function get(): string {
            return root.position;
        }

        function set(pos: string): void {
            root.setPosition(pos);
        }
    }
}
