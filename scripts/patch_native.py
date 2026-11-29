#!/usr/bin/env python3
"""在 CI 里给 flutter create 生成的平台工程打补丁。

1. Android：INTERNET 权限 + 允许明文 HTTP（部分音源直链是 http）+ minSdk 23
2. iOS：允许 HTTPS 之外的回源（音源 CDN）+ 后台音频
3. 关闭 AGP lint（插件生成代码会触发已知崩溃）
"""
import pathlib
import plistlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent

# ── Android ───────────────────────────────────────────────────────────
manifest = ROOT / "android/app/src/main/AndroidManifest.xml"
text = manifest.read_text(encoding="utf-8")
if "android.permission.INTERNET" not in text:
    text = text.replace(
        "<application",
        '<uses-permission android:name="android.permission.INTERNET"/>\n'
        '    <uses-permission android:name="android.permission.WAKE_LOCK"/>\n'
        '    <uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>\n'
        '    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK"/>\n'
        "<application",
        1,
    )
if "usesCleartextTraffic" not in text:
    text = re.sub(
        r"<application\b",
        '<application\n        android:usesCleartextTraffic="true"',
        text,
        count=1,
    )
manifest.write_text(text, encoding="utf-8")

app_gradle = ROOT / "android/app/build.gradle.kts"
if app_gradle.exists():
    g = app_gradle.read_text(encoding="utf-8")
    g = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 23", g)
    app_gradle.write_text(g, encoding="utf-8")
else:
    app_gradle = ROOT / "android/app/build.gradle"
    if app_gradle.exists():
        g = app_gradle.read_text(encoding="utf-8")
        g = re.sub(r"minSdk(Version)?\s+flutter\.minSdkVersion", "minSdkVersion 23", g)
        app_gradle.write_text(g, encoding="utf-8")

# ── iOS ───────────────────────────────────────────────────────────────
plist_path = ROOT / "ios/Runner/Info.plist"
with plist_path.open("rb") as fh:
    info = plistlib.load(fh)
info["NSAppTransportSecurity"] = {"NSAllowsArbitraryLoads": True}
info["UIApplicationSupportsIndirectInputEvents"] = True
modes = set(info.get("UIBackgroundModes", []))
modes.add("audio")
info["UIBackgroundModes"] = sorted(modes)
with plist_path.open("wb") as fh:
    plistlib.dump(info, fh)

# ── lint ──────────────────────────────────────────────────────────────
patch = """
// CI: 禁用 lint，插件生成代码会触发 AGP lint 的已知崩溃
subprojects {
    tasks.configureEach {
        if (name.startsWith("lint")) enabled = false
    }
}
"""
root_gradle_kts = ROOT / "android/build.gradle.kts"
root_gradle_groovy = ROOT / "android/build.gradle"
if root_gradle_kts.exists():
    t = root_gradle_kts.read_text(encoding="utf-8")
    if "禁用 lint" not in t:
        root_gradle_kts.write_text(t + patch, encoding="utf-8")
elif root_gradle_groovy.exists():
    t = root_gradle_groovy.read_text(encoding="utf-8")
    if "禁用 lint" not in t:
        root_gradle_groovy.write_text(t + patch, encoding="utf-8")

print("native config patched")
