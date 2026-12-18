import subprocess, sys, time

ADB = r"C:\Program Files\ASUS\GlideX\adb.exe"
PKG = "com.setlatro.android"
ACT = f"{PKG}/com.godot.game.GodotAppLauncher"
APK = "setlatro/Setlatro-Android.apk"


def adb(*args, binary=False):
    if binary:
        res = subprocess.run([ADB, *args], capture_output=True)
        return res.stdout
    res = subprocess.run([ADB, *args], capture_output=True, text=True, encoding="utf-8", errors="replace")
    return res.stdout + res.stderr


def screencap(path):
    png = adb("exec-out", "screencap", "-p", binary=True)
    with open(path, "wb") as f:
        f.write(png)
    print(f"Saved screenshot: {path} ({len(png)} bytes)")


def install_and_launch():
    print("Checking devices...")
    print(adb("devices").strip())
    print("Installing APK...")
    print(adb("install", "-r", APK).strip())
    adb("shell", "input", "keyevent", "KEYCODE_WAKEUP")
    adb("shell", "svc", "power", "stayon", "usb")
    adb("shell", "wm", "dismiss-keyguard")
    adb("shell", "am", "force-stop", PKG)
    time.sleep(0.4)
    adb("logcat", "-c")
    print(f"Launching {ACT}...")
    print(adb("shell", "am", "start", "-n", ACT).strip())

    for t in range(1, 7):
        time.sleep(1)
        pid = adb("shell", "pidof", PKG).strip()
        if t in (2, 4, 6):
            print(f"[t={t}s] PID={pid or 'NOT RUNNING'}")

    screencap("setlatro/screen_boot.png")
    log = adb("logcat", "-d", "-v", "brief")
    with open("setlatro/logcat_boot.txt", "w", encoding="utf-8") as f:
        f.write(log)
    lines = [l for l in log.splitlines() if any(k in l.lower() for k in ("godot", "setlatro", "script error", "parse error", "fatal", "crash", "exception"))]
    print(f"\n=== Relevant logcat lines ({len(lines)}) ===")
    for l in lines[-60:]:
        print(l)


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "launch"
    if cmd == "launch":
        install_and_launch()
    elif cmd == "tap":
        x, y = sys.argv[2], sys.argv[3]
        adb("shell", "input", "tap", x, y)
        time.sleep(float(sys.argv[4]) if len(sys.argv) > 4 else 1.2)
        if len(sys.argv) > 5:
            screencap(sys.argv[5])
    elif cmd == "shot":
        screencap(sys.argv[2])
    elif cmd == "size":
        print(adb("shell", "wm", "size").strip())
    elif cmd == "log":
        log = adb("logcat", "-d", "-s", "godot:V", "AndroidRuntime:E", "DEBUG:F")
        print(log[-6000:])
