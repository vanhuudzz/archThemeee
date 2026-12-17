pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string scriptPath: Quickshell.env("HOME") + "/.config/caelestia/ime-manager.py"

    property bool running: false
    property string currentIm: "keyboard-us"
    property bool isVi: false
    property string shortLabel: "EN"
    property string method: "Telex"

    function applyJson(rawText: string): void {
        const t = rawText.trim();
        if (!t)
            return;
        try {
            const d = JSON.parse(t);
            root.running = !!d.running;
            root.currentIm = d.im || "keyboard-us";
            root.isVi = !!d.isVi;
            root.shortLabel = d.shortLabel || (root.isVi ? "VI" : "EN");
            root.method = d.method || "Telex";
        } catch (e) {
            console.warn("Ime service parse error:", e);
        }
    }

    function refresh(): void {
        if (!statusProc.running)
            statusProc.running = true;
    }

    function toggle(): void {
        if (actionProc.running)
            return;
        actionProc.command = ["python3", root.scriptPath, "toggle"];
        actionProc.running = true;
    }

    function setIm(name: string): void {
        if (actionProc.running)
            return;
        actionProc.command = ["python3", root.scriptPath, "set", name];
        actionProc.running = true;
    }

    function setMethod(m: string): void {
        if (actionProc.running)
            return;
        actionProc.command = ["python3", root.scriptPath, "method", m];
        actionProc.running = true;
    }

    function openConfig(): void {
        configProc.running = true;
    }

    Component.onCompleted: refresh()

    Timer {
        id: refreshDebounce
        interval: 80
        onTriggered: root.refresh()
    }

    // Event-driven listener: zero idle CPU, instant sync on Ctrl+Space
    Process {
        id: dbusWatcher
        running: true
        command: ["dbus-monitor", "--session", "interface='org.kde.StatusNotifierItem',member='NewIcon'"]
        stdout: SplitParser {
            onRead: line => {
                if (line.indexOf("NewIcon") !== -1)
                    refreshDebounce.restart();
            }
        }
    }

    Process {
        id: statusProc
        command: ["python3", root.scriptPath, "status"]
        stdout: StdioCollector {
            onStreamFinished: root.applyJson(text)
        }
    }

    Process {
        id: actionProc
        stdout: StdioCollector {
            onStreamFinished: root.applyJson(text)
        }
    }

    Process {
        id: configProc
        command: ["fcitx5-configtool"]
    }
}
