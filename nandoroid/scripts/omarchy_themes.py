#!/usr/bin/env python3
"""Scan installed Omarchy themes (user + built-in) and emit JSON metadata."""

import json
import os
import re
import subprocess
import sys

IMAGE_EXTS = (".jpg", ".jpeg", ".png", ".webp", ".avif", ".bmp", ".gif")
HEX_RE = re.compile(r"#[0-9A-Fa-f]{6}")
KV_RE = re.compile(r'^\s*([A-Za-z0-9_-]+)\s*=\s*(?:"([^"]+)"|\'([^\']+)\'|([^\s#]+))')


def list_theme_slugs(user_dir: str, system_dir: str) -> list[str]:
    try:
        out = subprocess.check_output(
            ["omarchy-theme-list", "--folders"],
            stderr=subprocess.DEVNULL,
            text=True,
            timeout=3,
        )
        slugs = [line.strip() for line in out.splitlines() if line.strip()]
        if slugs:
            return slugs
    except Exception:
        pass

    seen: set[str] = set()
    for base in (user_dir, system_dir):
        if not os.path.isdir(base):
            continue
        for entry in os.listdir(base):
            full = os.path.join(base, entry)
            if os.path.isdir(full):
                seen.add(entry)
    return sorted(seen)


def humanize(slug: str) -> str:
    return " ".join(
        part.capitalize() for part in re.split(r"[-_]+", slug.strip()) if part
    )


def find_preview(theme_dir: str, slug: str) -> str:
    # 1. Explicit preview.<ext>
    try:
        for entry in sorted(os.listdir(theme_dir)):
            lower = entry.lower()
            if lower.startswith("preview.") and lower.endswith(IMAGE_EXTS):
                full = os.path.join(theme_dir, entry)
                if os.path.isfile(full):
                    return full
    except OSError:
        pass

    # 2. Static images in theme's backgrounds/ or user override backgrounds/<slug>/
    candidates: list[str] = []
    bg_dirs = [
        os.path.join(os.path.expanduser("~/.config/omarchy/backgrounds"), slug),
        os.path.join(theme_dir, "backgrounds"),
    ]
    for bg_dir in bg_dirs:
        if not os.path.isdir(bg_dir):
            continue
        try:
            for entry in sorted(os.listdir(bg_dir)):
                if entry.lower().endswith(IMAGE_EXTS):
                    full = os.path.join(bg_dir, entry)
                    if os.path.isfile(full):
                        candidates.append(full)
        except OSError:
            pass
        if candidates:
            return candidates[0]

    return ""


def parse_kv_file(path: str) -> dict[str, str]:
    data: dict[str, str] = {}
    if not os.path.isfile(path):
        return data
    try:
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            for line in f:
                s = line.strip()
                if not s or s.startswith("#"):
                    continue
                m = KV_RE.match(s)
                if m:
                    key = m.group(1).lower()
                    val = (m.group(2) or m.group(3) or m.group(4) or "").strip()
                    data[key] = val
    except OSError:
        pass
    return data


def parse_alacritty_colors(path: str) -> dict[str, str]:
    data: dict[str, str] = {}
    if not os.path.isfile(path):
        return data
    section = ""
    try:
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            for line in f:
                s = line.strip()
                if not s or s.startswith("#"):
                    continue
                if s.startswith("[") and s.endswith("]"):
                    section = s[1:-1].strip().lower()
                    continue
                m = KV_RE.match(s)
                if not m:
                    continue
                key = m.group(1).lower()
                val = (m.group(2) or m.group(3) or m.group(4) or "").strip()
                if not HEX_RE.fullmatch(val):
                    continue
                if section.endswith("primary") and key in ("background", "foreground"):
                    data[key] = val
                elif section.endswith("cursor") and key == "cursor":
                    data.setdefault("accent", val)
                elif section.endswith("normal"):
                    data.setdefault(key, val)
                elif section.endswith("bright"):
                    data.setdefault("bright_" + key, val)
    except OSError:
        pass
    return data


def is_dark_hex(hex_color: str) -> bool:
    s = hex_color.lstrip("#")
    if len(s) != 6:
        return True
    r, g, b = int(s[0:2], 16) / 255.0, int(s[2:4], 16) / 255.0, int(s[4:6], 16) / 255.0
    lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
    return lum < 0.48


def extract_swatches(theme_dir: str) -> tuple[str, str, str, str, bool]:
    colors = parse_kv_file(os.path.join(theme_dir, "colors.toml"))
    if not colors:
        colors = parse_alacritty_colors(os.path.join(theme_dir, "alacritty.toml"))

    def pick(keys: tuple[str, ...], fallback: str) -> str:
        for k in keys:
            v = colors.get(k, "")
            if HEX_RE.fullmatch(v):
                return v.lower()
        return fallback

    bg = pick(("background", "color0", "black"), "#181715")
    fg = pick(("foreground", "color7", "white"), "#e8ded1")
    accent = pick(("accent", "blue", "color4", "cyan", "color6", "red", "color1"), "#de7e3b")

    # Pick a distinct secondary swatch
    secondary = fg
    for k in ("magenta", "color5", "cyan", "color6", "green", "color2", "yellow", "color3", "red", "color1"):
        v = colors.get(k, "").lower()
        if HEX_RE.fullmatch(v) and v != accent and v != bg:
            secondary = v
            break

    mode = colors.get("mode", "").lower()
    if mode == "light":
        is_dark = False
    elif mode == "dark":
        is_dark = True
    elif os.path.exists(os.path.join(theme_dir, "light.mode")):
        is_dark = False
    else:
        is_dark = is_dark_hex(bg)

    return bg, fg, accent, secondary, is_dark


def main() -> int:
    home = os.path.expanduser("~")
    user_dir = os.path.join(home, ".config/omarchy/themes")
    omarchy_path = os.environ.get("OMARCHY_PATH", "/usr/share/omarchy")
    system_dir = os.path.join(omarchy_path, "themes")

    slugs = list_theme_slugs(user_dir, system_dir)
    themes = []
    for slug in slugs:
        user_path = os.path.join(user_dir, slug)
        sys_path = os.path.join(system_dir, slug)
        is_user = os.path.isdir(user_path)
        theme_dir = user_path if is_user else sys_path
        if not os.path.isdir(theme_dir):
            continue

        preview = find_preview(theme_dir, slug)
        if not preview and is_user and os.path.isdir(sys_path):
            preview = find_preview(sys_path, slug)

        bg, fg, accent, secondary, is_dark = extract_swatches(theme_dir)
        themes.append(
            {
                "slug": slug,
                "name": humanize(slug),
                "preview": ("file://" + preview) if preview else "",
                "bg": bg,
                "fg": fg,
                "accent": accent,
                "secondary": secondary,
                "isDark": is_dark,
                "isUser": is_user,
            }
        )

    json.dump(themes, sys.stdout)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
