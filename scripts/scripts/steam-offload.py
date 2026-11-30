#!/usr/bin/env python3
"""Safely toggle NVIDIA PRIME Offload for individual Steam games."""
from __future__ import annotations

import argparse
import datetime
import re
import shutil
import sys
from pathlib import Path

PREFIX = "nvidia-offload "
STEAM_ROOTS = [
    Path.home() / ".steam/steam",
    Path.home() / ".local/share/Steam",
    Path.home() / ".var/app/com.valvesoftware.Steam/.local/share/Steam",
]
TOKEN = re.compile(r'"((?:\\.|[^"\\])*)"|([{}])|//[^\n]*')


def decode(value):
    return re.sub(r'\\(["\\])', r'\1', value)


def encode(value):
    return str(value).replace("\\", "\\\\").replace('"', '\\"')


def parse_vdf(source):
    tokens = []
    for match in TOKEN.finditer(source):
        if match.group(1) is not None:
            tokens.append(("value", decode(match.group(1))))
        elif match.group(2):
            tokens.append((match.group(2), match.group(2)))
    position = 0

    def parse_object(nested=False):
        nonlocal position
        result = {}
        while position < len(tokens):
            kind, key = tokens[position]
            if kind == "}":
                position += 1
                if nested:
                    return result
                raise ValueError("Unexpected closing brace")
            if kind != "value":
                raise ValueError("Invalid VDF key")
            position += 1
            if position >= len(tokens):
                raise ValueError("Missing VDF value")
            value_kind, value = tokens[position]
            if value_kind == "{":
                position += 1
                result[key] = parse_object(True)
            elif value_kind == "value":
                position += 1
                result[key] = value
            else:
                raise ValueError("Invalid VDF value")
        if nested:
            raise ValueError("Unclosed VDF object")
        return result

    return parse_object()


def dump_vdf(data, depth=0):
    indent = "\t" * depth
    lines = []
    for key, value in data.items():
        quoted_key = '"' + encode(key) + '"'
        if isinstance(value, dict):
            lines.extend([indent + quoted_key, indent + "{", dump_vdf(value, depth + 1), indent + "}"])
        else:
            lines.append(indent + quoted_key + '\t\t"' + encode(value) + '"')
    return "\n".join(line for line in lines if line) + ("\n" if lines else "")


def find_configs():
    results = []
    for root in STEAM_ROOTS:
        userdata = root / "userdata"
        if userdata.is_dir():
            results.extend(userdata.glob("*/config/localconfig.vdf"))
    unique = {str(path.resolve()): path for path in results}
    return sorted(unique.values(), key=lambda p: p.stat().st_mtime, reverse=True)


def load(path):
    data = parse_vdf(path.read_text(encoding="utf-8"))
    try:
        apps = data["UserLocalConfigStore"]["Software"]["Valve"]["Steam"]["apps"]
    except KeyError as exc:
        raise ValueError("Steam app settings were not found in localconfig.vdf") from exc
    return data, apps


def get_game_name(steam_root, appid):
    manifest = steam_root / "steamapps" / ("appmanifest_" + str(appid) + ".acf")
    if manifest.exists():
        match = re.search(r'"name"\s+"([^"]+)"', manifest.read_text(encoding="utf-8", errors="replace"))
        if match:
            return match.group(1)
    return "Unknown game"


def update(path, appid, enabled):
    data, apps = load(path)
    game = apps.setdefault(appid, {})
    if not isinstance(game, dict):
        game = {}
        apps[appid] = game
    old = str(game.get("LaunchOptions", "")).strip()
    if enabled:
        if old.startswith(PREFIX):
            new = old
        elif "%command%" in old:
            new = PREFIX + old
        else:
            new = PREFIX + "%command%" + ((" " + old) if old else "")
    else:
        new = old
        if new.startswith(PREFIX):
            new = new[len(PREFIX):].strip()
    game["LaunchOptions"] = new

    stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M%S-%f")
    backup = path.with_name(path.name + ".bak-" + stamp)
    shutil.copy2(path, backup)
    path.write_text(dump_vdf(data), encoding="utf-8")
    print("Updated AppID", appid, "->", new or "(empty launch options)")
    print("Backup:", backup)


def main():
    parser = argparse.ArgumentParser(description="Manage Steam NVIDIA PRIME Offload launch options.")
    parser.add_argument("--config", type=Path, help="Specific localconfig.vdf to edit")
    sub = parser.add_subparsers(dest="action", required=True)
    sub.add_parser("list")
    for action in ("enable", "disable", "show"):
        item = sub.add_parser(action)
        item.add_argument("appid")
    args = parser.parse_args()

    configs = [args.config] if args.config else find_configs()
    if not configs:
        raise SystemExit("Steam config not found. Start Steam and sign in first.")
    path = configs[0]
    print("Steam config:", path)
    _, apps = load(path)
    steam_root = path.parents[3]

    if args.action == "list":
        for appid, game in sorted(apps.items(), key=lambda item: item[0]):
            launch = game.get("LaunchOptions", "") if isinstance(game, dict) else ""
            status = "NVIDIA OFFLOAD" if str(launch).startswith(PREFIX) else "default"
            print(f"{appid:>8}  {status:<14}  {get_game_name(steam_root, appid)}")
    elif args.action == "show":
        game = apps.get(args.appid)
        if game is None:
            raise SystemExit("AppID not found: " + args.appid)
        print(game.get("LaunchOptions", "") if isinstance(game, dict) else "")
    else:
        if not args.appid.isdigit():
            raise SystemExit("AppID must contain digits only.")
        update(path, args.appid, args.action == "enable")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError) as error:
        print("steam-offload:", error, file=sys.stderr)
        raise SystemExit(1)
