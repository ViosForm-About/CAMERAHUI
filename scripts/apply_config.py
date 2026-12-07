#!/usr/bin/env python3
"""
Sinkronisasi config/app_config.yaml ke Android, iOS, pubspec.yaml, dan Dart.
"""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
cfg_text = (ROOT / "config" / "app_config.yaml").read_text(encoding="utf-8")

def get_val(key: str, default: str) -> str:
    m = re.search(rf'^\s*{key}:\s*"?([^"\n]+)"?', cfg_text, re.MULTILINE)
    return m.group(1).strip() if m else default

app_name = get_val("name", "CameraHUI")
version = get_val("version", "1.0.0")
build_num = get_val("build_number", "1")
logo_path = get_val("logo_path", "image/logo.png")

dart_cfg = ROOT / "lib" / "config" / "app_settings.dart"
if dart_cfg.exists():
    txt = dart_cfg.read_text(encoding="utf-8")
    txt = re.sub(r"static const String appName = '.*?';", f"static const String appName = '{app_name}';", txt)
    txt = re.sub(r"static const String appVersion = '.*?';", f"static const String appVersion = '{version}';", txt)
    dart_cfg.write_text(txt, encoding="utf-8")

manifest = ROOT / "android" / "app" / "src" / "main" / "AndroidManifest.xml"
if manifest.exists():
    txt = manifest.read_text(encoding="utf-8")
    txt = re.sub(r'android:label="[^"]*"', f'android:label="{app_name}"', txt)
    manifest.write_text(txt, encoding="utf-8")

plist = ROOT / "ios" / "Runner" / "Info.plist"
if plist.exists():
    txt = plist.read_text(encoding="utf-8")
    txt = re.sub(
        r'(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)',
        rf'\g<1>{app_name}\g<2>',
        txt,
    )
    txt = re.sub(
        r'(<key>CFBundleName</key>\s*<string>)[^<]*(</string>)',
        rf'\g<1>{app_name}\g<2>',
        txt,
    )
    plist.write_text(txt, encoding="utf-8")

pubspec = ROOT / "pubspec.yaml"
if pubspec.exists():
    txt = pubspec.read_text(encoding="utf-8")
    txt = re.sub(r'^version:.*$', f'version: {version}+{build_num}', txt, flags=re.MULTILINE)
    txt = re.sub(r'image_path:\s*"[^"]*"', f'image_path: "{logo_path}"', txt)
    pubspec.write_text(txt, encoding="utf-8")

print(f"Applied config: name={app_name}, version={version}+{build_num}, logo={logo_path}")
