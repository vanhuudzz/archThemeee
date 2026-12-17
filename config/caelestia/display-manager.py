#!/usr/bin/env python3
"""Hyprland monitor layout helper for Caelestia Nexus Display settings."""

import json
import os
import subprocess
import sys
from pathlib import Path

CONFIG_DIR = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config")) / "caelestia"
MONITORS_LUA = CONFIG_DIR / "hypr-monitors.lua"
HYPR_USER_LUA = CONFIG_DIR / "hypr-user.lua"
REQUIRE_LINE = 'pcall(require, "hypr-monitors")'


def run_hyprctl(*args: str) -> str:
    proc = subprocess.run(["hyprctl", *args], capture_output=True, text=True, check=True)
    return proc.stdout


def get_raw_monitors() -> list[dict]:
    out = run_hyprctl("monitors", "all", "-j")
    return json.loads(out)


def pick_primary(monitors: list[dict], preferred: str | None = None) -> str:
    names = [m["name"] for m in monitors]
    if preferred and preferred in names:
        return preferred
    for m in monitors:
        if m["name"].startswith("eDP"):
            return m["name"]
    for m in monitors:
        if not m.get("disabled", False):
            return m["name"]
    return names[0] if names else ""


def parse_mode_dims(mode: str) -> tuple[int, int] | None:
    if not mode or "x" not in mode:
        return None
    try:
        res = mode.split("@")[0]
        w, h = res.split("x")
        return int(w), int(h)
    except (ValueError, IndexError):
        return None


def logical_size(width: int, height: int, scale: float, transform: int) -> tuple[int, int]:
    if transform in (1, 3, 5, 7):
        width, height = height, width
    s = scale if scale and scale > 0 else 1.0
    return max(1, round(width / s)), max(1, round(height / s))


def clean_modes(raw_modes: list[str], fallback_w: int, fallback_h: int, fallback_hz: float) -> list[str]:
    seen = set()
    result = []
    for m in raw_modes or []:
        cleaned = m.replace("Hz", "").strip()
        if cleaned and cleaned not in seen:
            seen.add(cleaned)
            result.append(cleaned)
    if not result and fallback_w > 0 and fallback_h > 0:
        result.append(f"{fallback_w}x{fallback_h}@{fallback_hz:.2f}")
    return result


def match_current_mode(modes: list[str], width: int, height: int, hz: float) -> str:
    prefix = f"{width}x{height}@"
    candidates = [m for m in modes if m.startswith(prefix)]
    if candidates:
        def hz_diff(m: str) -> float:
            try:
                return abs(float(m.split("@")[1]) - hz)
            except (ValueError, IndexError):
                return 9999.0
        return min(candidates, key=hz_diff)
    return f"{width}x{height}@{hz:.2f}" if width > 0 and height > 0 else "preferred"


def detect_relative_pos(mon: dict, prim: dict) -> tuple[str, str]:
    if mon["name"] == prim["name"]:
        return "primary", "start"
    if mon["disabled"]:
        return "disabled", "start"
    mirror = mon.get("mirrorOf", "none")
    if mirror and mirror != "none":
        return "mirror", "start"

    px, py = prim["x"], prim["y"]
    plw, plh = prim["logicalWidth"], prim["logicalHeight"]
    mx, my = mon["x"], mon["y"]
    mlw, mlh = mon["logicalWidth"], mon["logicalHeight"]

    def axis_align(m_start: int, m_size: int, p_start: int, p_size: int) -> str:
        if abs(m_start - p_start) <= 24:
            return "start"
        if abs((m_start + m_size) - (p_start + p_size)) <= 24:
            return "end"
        return "center"

    if mx >= px + plw - 24:
        return "right", axis_align(my, mlh, py, plh)
    if mx + mlw <= px + 24:
        return "left", axis_align(my, mlh, py, plh)
    if my + mlh <= py + 24:
        return "above", axis_align(mx, mlw, px, plw)
    if my >= py + plh - 24:
        return "below", axis_align(mx, mlw, px, plw)

    dx = (mx + mlw / 2) - (px + plw / 2)
    dy = (my + mlh / 2) - (py + plh / 2)
    if abs(dx) >= abs(dy):
        return ("right" if dx >= 0 else "left"), axis_align(my, mlh, py, plh)
    return ("below" if dy >= 0 else "above"), axis_align(mx, mlw, px, plw)


def build_state(preferred_primary: str | None = None) -> dict:
    raw = get_raw_monitors()
    primary_name = pick_primary(raw, preferred_primary)

    monitors = []
    for m in raw:
        w = int(m.get("width", 0))
        h = int(m.get("height", 0))
        hz = float(m.get("refreshRate", 60.0))
        scale = float(m.get("scale", 1.0)) or 1.0
        transform = int(m.get("transform", 0))
        lw, lh = logical_size(w, h, scale, transform)
        modes = clean_modes(m.get("availableModes", []), w, h, hz)
        cur_mode = match_current_mode(modes, w, h, hz)
        monitors.append({
            "name": m["name"],
            "description": m.get("description", ""),
            "make": m.get("make", ""),
            "model": m.get("model", ""),
            "width": w,
            "height": h,
            "logicalWidth": lw,
            "logicalHeight": lh,
            "refreshRate": round(hz, 2),
            "x": int(m.get("x", 0)),
            "y": int(m.get("y", 0)),
            "scale": round(scale, 4),
            "transform": transform,
            "disabled": bool(m.get("disabled", False)),
            "mirrorOf": m.get("mirrorOf", "none") or "none",
            "focused": bool(m.get("focused", False)),
            "isPrimary": m["name"] == primary_name,
            "currentMode": cur_mode,
            "availableModes": modes,
        })

    prim = next((m for m in monitors if m["name"] == primary_name), None)
    for m in monitors:
        if prim:
            rel, align = detect_relative_pos(m, prim)
        else:
            rel, align = "primary", "start"
        m["relativePos"] = rel
        m["alignment"] = align

    # Sort primary first, then by name
    monitors.sort(key=lambda m: (0 if m["isPrimary"] else 1, m["name"]))
    return {"primary": primary_name, "monitors": monitors}


def lua_escape(s: str) -> str:
    return s.replace("\\", "\\\\").replace('"', '\\"')


def format_scale(s: float) -> str:
    if abs(s - round(s)) < 1e-6:
        return str(int(round(s)))
    return f"{s:.4f}".rstrip("0").rstrip(".")


def monitor_to_lua(entry: dict) -> str:
    name = lua_escape(entry["name"])
    if entry["disabled"]:
        return f'hl.monitor({{ output = "{name}", disabled = true }})'
    parts = [
        f'output = "{name}"',
        f'mode = "{lua_escape(entry["mode"])}"',
        f'position = "{entry["x"]}x{entry["y"]}"',
        f'scale = {format_scale(entry["scale"])}',
    ]
    if entry.get("transform", 0):
        parts.append(f'transform = {int(entry["transform"])}')
    mirror = entry.get("mirrorOf", "none")
    if mirror and mirror != "none":
        parts.append(f'mirror = "{lua_escape(mirror)}"')
    return "hl.monitor({ " + ", ".join(parts) + " })"


def ensure_hypr_user_loads_monitors() -> None:
    CONFIG_DIR.mkdir(parents=True, exist_ok=True)
    if HYPR_USER_LUA.exists():
        content = HYPR_USER_LUA.read_text(encoding="utf-8")
        if "hypr-monitors" in content:
            return
        sep = "" if (not content or content.endswith("\n")) else "\n"
        HYPR_USER_LUA.write_text(
            f"{content}{sep}-- Load display layout managed by Caelestia Settings\n{REQUIRE_LINE}\n",
            encoding="utf-8",
        )
    else:
        HYPR_USER_LUA.write_text(
            f"-- Load display layout managed by Caelestia Settings\n{REQUIRE_LINE}\n",
            encoding="utf-8",
        )


def save_and_apply(entries: list[dict]) -> None:
    CONFIG_DIR.mkdir(parents=True, exist_ok=True)

    # Always apply enabled monitors before disabled ones so Hyprland never hits 0 active displays
    ordered = [e for e in entries if not e["disabled"]] + [e for e in entries if e["disabled"]]

    lines = [
        "-- Auto-generated by Caelestia Display Settings",
        "-- Do not edit manually if using Settings -> Display",
        "",
    ]
    for e in ordered:
        lines.append(monitor_to_lua(e))

    for e in ordered:
        run_hyprctl("eval", monitor_to_lua(e))

    MONITORS_LUA.write_text("\n".join(lines) + "\n", encoding="utf-8")
    ensure_hypr_user_loads_monitors()


def align_coord(origin: int, prim_size: int, target_size: int, alignment: str) -> int:
    if alignment == "end":
        return origin + (prim_size - target_size)
    if alignment == "center":
        return origin + round((prim_size - target_size) / 2)
    return origin


def ensure_valid_mode(entry: dict, mon_info: dict) -> None:
    if not parse_mode_dims(entry["mode"]) or entry["width"] <= 0 or entry["height"] <= 0:
        avail = mon_info.get("availableModes", [])
        entry["mode"] = avail[0] if avail else "preferred"
        dims = parse_mode_dims(entry["mode"])
        if dims:
            entry["width"], entry["height"] = dims


def apply_update(payload: dict) -> dict:
    state = build_state(payload.get("primary"))
    monitors = state["monitors"]
    if not monitors:
        return state

    primary_name = state["primary"]
    by_name = {m["name"]: m for m in monitors}

    # Build mutable entries
    entries = []
    for m in monitors:
        entries.append({
            "name": m["name"],
            "isPrimary": m["name"] == primary_name,
            "mode": m["currentMode"],
            "scale": m["scale"],
            "transform": m["transform"],
            "disabled": m["disabled"],
            "mirrorOf": m["mirrorOf"],
            "x": m["x"],
            "y": m["y"],
            "width": m["width"],
            "height": m["height"],
            "relativePos": m["relativePos"],
            "alignment": m["alignment"],
        })

    e_by_name = {e["name"]: e for e in entries}
    p = e_by_name[primary_name]
    display_mode = payload.get("displayMode")

    if display_mode:
        secondaries = [e for e in entries if not e["isPrimary"]]
        if display_mode == "primary_only":
            p["disabled"] = False
            p["mirrorOf"] = "none"
            ensure_valid_mode(p, by_name[primary_name])
            for s in secondaries:
                s["disabled"] = True
                s["mirrorOf"] = "none"
        elif display_mode == "secondary_only":
            if not secondaries:
                raise ValueError("No secondary display connected")
            p["disabled"] = True
            p["mirrorOf"] = "none"
            for s in secondaries:
                s["disabled"] = False
                s["mirrorOf"] = "none"
                ensure_valid_mode(s, by_name[s["name"]])
        elif display_mode == "extend":
            p["disabled"] = False
            p["mirrorOf"] = "none"
            ensure_valid_mode(p, by_name[primary_name])
            for s in secondaries:
                s["disabled"] = False
                s["mirrorOf"] = "none"
                ensure_valid_mode(s, by_name[s["name"]])
                if s["relativePos"] in ("disabled", "mirror", "primary", ""):
                    s["relativePos"] = "right"
        elif display_mode == "mirror":
            if not secondaries:
                raise ValueError("No secondary display connected")
            p["disabled"] = False
            p["mirrorOf"] = "none"
            ensure_valid_mode(p, by_name[primary_name])
            for s in secondaries:
                s["disabled"] = False
                s["relativePos"] = "mirror"
                s["mirrorOf"] = primary_name
                ensure_valid_mode(s, by_name[s["name"]])
        else:
            raise ValueError(f"Unknown display mode: {display_mode}")
    else:
        target_name = payload.get("target")
        if target_name not in by_name:
            raise ValueError(f"Unknown monitor: {target_name}")
        t = e_by_name[target_name]

        # Apply property updates to target
        if "mode" in payload and payload["mode"]:
            t["mode"] = str(payload["mode"])
            dims = parse_mode_dims(t["mode"])
            if dims:
                t["width"], t["height"] = dims
        if "scale" in payload and payload["scale"] is not None:
            t["scale"] = float(payload["scale"])
        if "transform" in payload and payload["transform"] is not None:
            t["transform"] = int(payload["transform"])
        if "disabled" in payload and payload["disabled"] is not None:
            want_disabled = bool(payload["disabled"])
            if want_disabled:
                other_enabled = [e for e in entries if e["name"] != target_name and not e["disabled"]]
                if not other_enabled:
                    raise ValueError("Cannot disable the last active monitor")
            t["disabled"] = want_disabled
            if not want_disabled:
                t["mirrorOf"] = "none"
                if t["relativePos"] == "disabled":
                    t["relativePos"] = "right"
                ensure_valid_mode(t, by_name[target_name])

        if not t["isPrimary"]:
            if "relativePos" in payload and payload["relativePos"]:
                rel = str(payload["relativePos"])
                t["relativePos"] = rel
                t["disabled"] = False
                ensure_valid_mode(t, by_name[target_name])
                # Ensure primary is active when positioning relative to it
                p["disabled"] = False
                p["mirrorOf"] = "none"
                ensure_valid_mode(p, by_name[primary_name])
                if rel == "mirror":
                    t["mirrorOf"] = primary_name
                else:
                    t["mirrorOf"] = "none"
            if "alignment" in payload and payload["alignment"]:
                t["alignment"] = str(payload["alignment"])

    # Recompute coordinates for all enabled non-mirrored monitors
    if p["disabled"]:
        cursor_x = 0
        for e in entries:
            if e["disabled"]:
                continue
            if e["mirrorOf"] != "none":
                e["x"], e["y"] = 0, 0
                continue
            e["x"], e["y"] = cursor_x, 0
            elw, _ = logical_size(e["width"], e["height"], e["scale"], e["transform"])
            cursor_x += elw
    else:
        plw, plh = logical_size(p["width"], p["height"], p["scale"], p["transform"])
        p["x"], p["y"] = 0, 0

        for e in entries:
            if e["name"] == primary_name or e["disabled"]:
                continue
            if e["mirrorOf"] != "none":
                e["x"], e["y"] = 0, 0
                continue

            tlw, tlh = logical_size(e["width"], e["height"], e["scale"], e["transform"])
            rel = e["relativePos"]
            align = e.get("alignment", "start")

            if rel == "left":
                e["x"] = -tlw
                e["y"] = align_coord(0, plh, tlh, align)
            elif rel == "above":
                e["x"] = align_coord(0, plw, tlw, align)
                e["y"] = -tlh
            elif rel == "below":
                e["x"] = align_coord(0, plw, tlw, align)
                e["y"] = plh
            else:  # right (default)
                e["x"] = plw
                e["y"] = align_coord(0, plh, tlh, align)

        # Normalize so minimum x and y are 0 (avoids negative coordinates)
        active = [e for e in entries if not e["disabled"] and e["mirrorOf"] == "none"]
        if active:
            min_x = min(e["x"] for e in active)
            min_y = min(e["y"] for e in active)
            for e in active:
                e["x"] -= min_x
                e["y"] -= min_y

    save_and_apply(entries)
    return build_state(primary_name)


def main() -> None:
    if len(sys.argv) < 2:
        print("Usage: display-manager.py [list|apply <json>]", file=sys.stderr)
        sys.exit(1)

    cmd = sys.argv[1]
    try:
        if cmd == "list":
            print(json.dumps(build_state()))
        elif cmd == "apply":
            if len(sys.argv) < 3:
                raise ValueError("Missing JSON payload")
            payload = json.loads(sys.argv[2])
            print(json.dumps(apply_update(payload)))
        else:
            raise ValueError(f"Unknown command: {cmd}")
    except Exception as exc:
        print(json.dumps({"error": str(exc)}), file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
