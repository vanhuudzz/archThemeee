#!/usr/bin/env python3
"""Collects Hyprland keybinds from Caelestia Lua configs for the bar Hotkeys popout."""

import json
import os
import re
from pathlib import Path

CONFIG_HOME = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))
VARS_LUA = CONFIG_HOME / "hypr" / "variables.lua"
USER_VARS_LUA = CONFIG_HOME / "caelestia" / "hypr-vars.lua"
USER_HYPR_LUA = CONFIG_HOME / "caelestia" / "hypr-user.lua"

KEY_LABELS = {
    "SUPER": "Super",
    "SUPER_L": "Super",
    "CTRL": "Ctrl",
    "ALT": "Alt",
    "SHIFT": "Shift",
    "TAB": "Tab",
    "RETURN": "Enter",
    "ESCAPE": "Esc",
    "SPACE": "Space",
    "BACKSPACE": "Bksp",
    "DELETE": "Del",
    "MINUS": "-",
    "EQUAL": "=",
    "COMMA": ",",
    "PERIOD": ".",
    "BACKSLASH": "\\",
    "PAGE_UP": "PgUp",
    "PAGE_DOWN": "PgDn",
    "MOUSE_UP": "Scroll↑",
    "MOUSE_DOWN": "Scroll↓",
    "MOUSE:272": "LMB",
    "MOUSE:273": "RMB",
    "LEFT": "←",
    "RIGHT": "→",
    "UP": "↑",
    "DOWN": "↓",
    "PRINT": "Print",
}


def strip_lua_comments(text: str) -> str:
    return re.sub(r"--[^\n]*", "", text)


def parse_lua_table(path: Path) -> dict[str, str | list[str]]:
    if not path.exists():
        return {}
    text = strip_lua_comments(path.read_text(encoding="utf-8", errors="ignore"))
    result: dict[str, str | list[str]] = {}

    # Match key = { "a", "b" }
    for m in re.finditer(r'\b([A-Za-z_][A-Za-z0-9_]*)\s*=\s*\{([^}]*)\}', text):
        k, body = m.group(1), m.group(2)
        items = re.findall(r'"([^"]*)"|\'([^\']*)\'', body)
        vals = [a or b for a, b in items if (a or b).strip()]
        if vals:
            result[k] = vals

    # Match key = "value" or key = number
    for m in re.finditer(r'\b([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(?:"([^"]*)"|\'([^\']*)\'|([0-9]+(?:\.[0-9]+)?))', text):
        k = m.group(1)
        if k in result:
            continue
        v = m.group(2) if m.group(2) is not None else (m.group(3) if m.group(3) is not None else m.group(4))
        if v is not None:
            result[k] = v

    return result


def format_combo(raw: str) -> list[str]:
    parts = [p.strip() for p in raw.split("+") if p.strip()]
    # Special case: SUPER + SUPER_L -> just ["Super"]
    if len(parts) == 2 and parts[0].upper() == "SUPER" and parts[1].upper() == "SUPER_L":
        return ["Super"]
    out = []
    for p in parts:
        u = p.upper()
        out.append(KEY_LABELS.get(u, p if len(p) > 1 else p.upper()))
    return out


def as_combos(val: str | list[str] | None, extra: list[str] | None = None) -> list[list[str]]:
    raws: list[str] = []
    if isinstance(val, list):
        raws.extend(val)
    elif isinstance(val, str) and val.strip():
        raws.append(val)
    if extra:
        raws.extend(extra)
    seen = set()
    combos = []
    for r in raws:
        c = format_combo(r)
        key = "+".join(c)
        if c and key not in seen:
            seen.add(key)
            combos.append(c)
    return combos


def with_suffix(base: str | list[str] | None, suffix: str) -> list[list[str]]:
    if isinstance(base, str) and base.strip():
        return [format_combo(f"{base} + {suffix}")]
    return []


def parse_user_binds(path: Path) -> list[dict]:
    if not path.exists():
        return []
    text = strip_lua_comments(path.read_text(encoding="utf-8", errors="ignore"))
    items = []
    for m in re.finditer(r'hl\.bind\(\s*["\']([^"\']+)["\']\s*,\s*([^,\n)]+)', text):
        combo, action = m.group(1).strip(), m.group(2).strip()
        items.append({
            "category": "Custom",
            "label": action[:48],
            "combos": [format_combo(combo)],
        })
    return items


def build_hotkeys() -> dict:
    v = parse_lua_table(VARS_LUA)
    v.update(parse_lua_table(USER_VARS_LUA))

    def g(key: str, default: str | list[str] = "") -> str | list[str]:
        return v.get(key, default)

    term = str(g("terminal", "foot"))
    browser = str(g("browser", "firefox"))
    editor = str(g("editor", "codium"))
    files = str(g("fileExplorer", "thunar"))
    audio_app = str(g("audioSettings", "pwvucontrol"))
    vol_step = str(g("volumeStep", "10"))

    entries: list[dict] = []

    def add(cat: str, label: str, combos: list[list[str]]) -> None:
        if combos:
            entries.append({"category": cat, "label": label, "combos": combos})

    # Shell
    add("Shell", "App launcher", as_combos(g("kbLauncher", "SUPER + SUPER_L")))
    add("Shell", "Toggle sidebar", as_combos(g("kbShowSidebar", "SUPER + N")))
    add("Shell", "Show all panels", as_combos(g("kbShowPanels", "SUPER + K")))
    add("Shell", "Clear notifications", as_combos(g("kbClearNotifs", "CTRL + ALT + C")))
    add("Shell", "Session menu", as_combos(g("kbSession", "CTRL + ALT + Delete")))
    add("Shell", "Lock screen", as_combos(g("kbLock", "SUPER + L")))
    add("Shell", "Restore lock screen", as_combos(g("kbRestoreLock", "SUPER + ALT + L")))
    add("Shell", "Sleep / Suspend", as_combos(g("kbSleep", "SUPER + SHIFT + L")))
    add("Shell", "Restart shell", [format_combo("CTRL + SUPER + ALT + R")])
    add("Shell", "Kill shell", [format_combo("CTRL + SUPER + SHIFT + R")])

    # Apps
    add("Apps", f"Terminal ({term})", as_combos(g("kbTerminal", "SUPER + T")))
    add("Apps", f"Browser ({browser})", as_combos(g("kbBrowser", "SUPER + W")))
    add("Apps", f"Editor ({editor})", as_combos(g("kbEditor", "SUPER + C")))
    add("Apps", f"File explorer ({files})", as_combos(g("kbFileExplorer", "SUPER + E")))
    add("Apps", f"Audio settings ({audio_app})", as_combos(g("kbAudioSettings", "CTRL + ALT + V")))

    # Window
    add("Window", "Close window", as_combos(g("kbCloseWindow", "SUPER + Q")))
    add("Window", "Focus window", [["Super", "←/→/↑/↓"]])
    add("Window", "Move window", [["Super", "Shift", "←/→/↑/↓"]])
    add("Window", "Drag / Move window", as_combos(g("kbMoveWindow", "SUPER + Z"), ["SUPER + mouse:272"]))
    add("Window", "Drag / Resize window", as_combos(g("kbResizeWindow", "SUPER + X"), ["SUPER + mouse:273"]))
    add("Window", "Decrease width", as_combos(g("kbWindowDecreaseWidth")))
    add("Window", "Increase width", as_combos(g("kbWindowIncreaseWidth")))
    add("Window", "Decrease height", as_combos(g("kbWindowDecreaseHeight")))
    add("Window", "Increase height", as_combos(g("kbWindowIncreaseHeight")))
    add("Window", "Fullscreen", as_combos(g("kbWindowFullscreen", "SUPER + F")))
    add("Window", "Maximize (bordered)", as_combos(g("kbWindowBorderedFullscreen", "SUPER + ALT + F")))
    add("Window", "Toggle floating", as_combos(g("kbToggleWindowFloating", "SUPER + ALT + Space")))
    add("Window", "Pin window", as_combos(g("kbPinWindow", "SUPER + P")))
    add("Window", "Picture-in-Picture", as_combos(g("kbWindowPip", "SUPER + ALT + Backslash")))
    add("Window", "Center window", as_combos(g("kbCenterWindow", "CTRL + SUPER + Backslash")))
    add("Window", "Resize 55×70% & center", as_combos(g("kbNormalizeWindow", "CTRL + SUPER + ALT + Backslash")))
    add("Window", "Cycle next / prev", as_combos(g("kbWindowCycleNext", "ALT + TAB"), [str(g("kbWindowCyclePrev", "SHIFT + ALT + TAB"))]))
    add("Window", "Toggle window group", as_combos(g("kbToggleGroup", "SUPER + Comma")))
    add("Window", "Next / prev in group", as_combos(g("kbWindowGroupCycleNext"), [str(g("kbWindowGroupCyclePrev"))]))
    add("Window", "Move out of group", as_combos(g("kbUngroup", "SUPER + U")))
    add("Window", "Lock active group", as_combos(g("kbGroupLockActive", "SUPER + SHIFT + Comma")))

    # Workspace
    add("Workspace", "Switch workspace 1–0", with_suffix(g("kbGoToWs", "SUPER"), "1–0"))
    add("Workspace", "Move window to 1–0", with_suffix(g("kbMoveWinToWs", "SUPER + ALT"), "1–0"))
    add("Workspace", "Move silent to 1–0", with_suffix(g("kbMoveWinToWsSilent", "SUPER + SHIFT"), "1–0"))
    add("Workspace", "Switch ws group 1–0", with_suffix(g("kbGoToWsGroup", "CTRL + SUPER"), "1–0"))
    add("Workspace", "Move win to group 1–0", with_suffix(g("kbMoveWinToWsGroup", "CTRL + SUPER + ALT"), "1–0"))
    add("Workspace", "Previous workspace", as_combos(g("kbPrevWs")))
    add("Workspace", "Next workspace", as_combos(g("kbNextWs")))
    add("Workspace", "Move win to prev ws", as_combos(g("kbMoveWinToWsPrev")))
    add("Workspace", "Move win to next ws", as_combos(g("kbMoveWinToWsNext")))
    add("Workspace", "Move win to special", as_combos(g("kbMoveWinToWsSpecial")))
    add("Workspace", "Move win out of special", as_combos(g("kbMoveWinFromWsSpecial")))
    add("Workspace", "Toggle scratchpad", as_combos(g("kbSpecialWs", "SUPER + S")))
    add("Workspace", "Toggle system monitor", as_combos(g("kbSystemMonitorWs", "CTRL + SHIFT + Escape")))
    add("Workspace", "Toggle music ws", as_combos(g("kbMusicWs", "SUPER + M")))
    add("Workspace", "Toggle communication ws", as_combos(g("kbCommunicationWs", "SUPER + D")))
    add("Workspace", "Toggle todo ws", as_combos(g("kbTodoWs", "SUPER + R")))

    # Tools
    add("Tools", "Screenshot (full)", as_combos(g("kbScreenshot", "Print")))
    add("Tools", "Screenshot (freeze)", as_combos(g("kbScreenshotFreeze", "SUPER + SHIFT + S")))
    add("Tools", "Screenshot (region)", as_combos(g("kbScreenshotRegion", "SUPER + SHIFT + ALT + S")))
    add("Tools", "Record fullscreen", as_combos(g("kbRecord", "CTRL + ALT + R")))
    add("Tools", "Record with sound", as_combos(g("kbRecordSound", "SUPER + ALT + R")))
    add("Tools", "Record region", as_combos(g("kbRecordRegion", "SUPER + SHIFT + ALT + R")))
    add("Tools", "Color picker", as_combos(g("kbColorPicker", "SUPER + SHIFT + C")))
    add("Tools", "Clipboard history", as_combos(g("kbClipboard", "SUPER + V")))
    add("Tools", "Clipboard (delete)", as_combos(g("kbClipboardDel", "SUPER + ALT + V")))
    add("Tools", "Paste latest clip", as_combos(g("kbClipboardPasteLatest", "CTRL + SHIFT + ALT + V")))
    add("Tools", "Emoji picker", as_combos(g("kbEmoji", "SUPER + Period")))

    # Media
    add("Media", "Play / Pause", as_combos(g("kbMediaToggle", "CTRL + SUPER + Space")))
    add("Media", "Next track", as_combos(g("kbMediaNext", "CTRL + SUPER + Equal")))
    add("Media", "Previous track", as_combos(g("kbMediaPrev", "CTRL + SUPER + Minus")))
    add("Media", "Stop playback", as_combos(g("kbMediaStop", "CTRL + SUPER + Backspace")))
    add("Media", "Mute volume", as_combos(g("kbVolumeMute", "SUPER + SHIFT + M")))
    add("Media", f"Volume ±{vol_step}%", [["Vol↑ / Vol↓"]])
    add("Media", "Brightness ±", [["Bright↑ / Bright↓"]])

    entries.extend(parse_user_binds(USER_HYPR_LUA))

    categories = ["All", "Shell", "Apps", "Window", "Workspace", "Tools", "Media"]
    if any(e["category"] == "Custom" for e in entries):
        categories.append("Custom")

    return {"categories": categories, "entries": entries}


if __name__ == "__main__":
    print(json.dumps(build_hotkeys(), ensure_ascii=False))
