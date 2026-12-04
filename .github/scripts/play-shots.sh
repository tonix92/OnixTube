#!/usr/bin/env bash
# Screenshot-e për Google Play nga emulatori (thirret nga android-screenshots.yml).
set -x
mkdir -p shots
PKG=app.onixtube
ACT=app.onixtube.android.MainActivity
APK=$(ls android/app/build/outputs/apk/play/debug/*.apk | head -1)

adb install -r "$APK"
# 9:18 (Play kërkon raport maksimal 2:1)
adb shell wm size 1080x2160
adb shell wm density 420
adb shell cmd uimode night yes
# Shiriti i statusit i pastër (demo mode)
adb shell settings put global sysui_demo_allowed 1
adb shell am broadcast -a com.android.systemui.demo -e command enter
adb shell am broadcast -a com.android.systemui.demo -e command clock -e hhmm 0941
adb shell am broadcast -a com.android.systemui.demo -e command battery -e level 100 -e plugged false
adb shell am broadcast -a com.android.systemui.demo -e command network -e wifi show -e level 4
adb shell am broadcast -a com.android.systemui.demo -e command notifications -e visible false

shot() { sleep "${2:-3}"; adb exec-out screencap -p > "shots/$1.png"; }

# Prek elementin me tekstin e dhënë (nga uiautomator dump)
tap_text() {
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null
  adb pull /sdcard/ui.xml /tmp/ui.xml >/dev/null
  python3 - "$1" <<'EOF'
import re, sys, subprocess
xml = open('/tmp/ui.xml', encoding='utf-8').read()
for m in re.finditer(r'<node [^>]*>', xml):
    n = m.group(0)
    if f'text="{sys.argv[1]}"' in n or f'content-desc="{sys.argv[1]}"' in n:
        b = list(map(int, re.findall(r'\d+', re.search(r'bounds="([^"]+)"', n).group(1))))
        x, y = (b[0] + b[2]) // 2, (b[1] + b[3]) // 2
        subprocess.run(['adb', 'shell', 'input', 'tap', str(x), str(y)])
        break
EOF
}

# 1) Ekrani kryesor
adb shell am start -W -n $PKG/$ACT
shot 01_home 6

# 2) Cilësimet
tap_text "Settings"
shot 02_settings 3
tap_text "Home"
sleep 2

# 3) Shfletuesi me një video (Big Buck Bunny, licencë Creative Commons)
adb shell am start -W -n $PKG/$ACT -a android.intent.action.VIEW -d "https://vimeo.com/1084537"
shot 03_browser 20
adb shell input tap 540 600
shot 04_playing 10

# 5) Picture-in-Picture mbi ekranin bazë
adb shell input keyevent KEYCODE_HOME
shot 05_pip 6

# 6) Kthehu te appi dhe hap Historinë
adb shell am start -W -n $PKG/$ACT
sleep 3
adb shell input keyevent KEYCODE_BACK
sleep 2
adb shell am start -W -n $PKG/$ACT
tap_text "History"
shot 06_history 3

ls -la shots
exit 0
