#!/usr/bin/env python3
"""End-to-end UI smoke test for Nyshale Videos.

Runs the real compiled binary under Xvfb, drives it with xdotool (real key
and mouse events) and asserts on the JSON state dump the app writes when
NYSHALE_VIDEOS_STATE_FILE is set.

Usage (inside Debian 13 with xvfb, xdotool, ffmpeg, python3):
    xvfb-run -a -s "-screen 0 1600x1000x24" python3 tests/ui_smoke.py build/nyshale-videos
"""
import json
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile
import time

BIN = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else "build/nyshale-videos")


class Harness:
    def __init__(self):
        self.root = pathlib.Path(tempfile.mkdtemp(prefix="nyshale-videos-ui-"))
        for d in ("run", "data", "cache", "media"):
            (self.root / d).mkdir(parents=True, exist_ok=True)
        os.chmod(self.root / "run", 0o700)
        self.failures = []
        self.checks = 0
        self.app_counter = 0
        self.video = self.make_video()

    def expect(self, name, condition, detail=""):
        self.checks += 1
        if condition:
            print(f"PASS  {name}")
        else:
            print(f"FAIL  {name}" + (f"  ({detail})" if detail else ""))
            self.failures.append(name)

    def wait_until(self, predicate, timeout=4.0, interval=0.05):
        deadline = time.time() + timeout
        value = None
        while time.time() < deadline:
            try:
                value = predicate()
                if value:
                    return value
            except Exception:
                pass
            time.sleep(interval)
        return None

    def make_video(self):
        media = self.root / "media"
        meta = media / "meta.txt"
        meta.write_text(
            ";FFMETADATA1\n"
            "title=UI Smoke Clip\n"
            "artist=Test Artist\n"
            "[CHAPTER]\nTIMEBASE=1/1000\nSTART=0\nEND=6000\ntitle=First Half\n"
            "[CHAPTER]\nTIMEBASE=1/1000\nSTART=6000\nEND=12000\ntitle=Second Half\n"
        )
        clip = media / "smoke.mkv"
        result = subprocess.run(
            ["ffmpeg", "-v", "error", "-y",
             "-f", "lavfi", "-i", "testsrc2=size=640x360:rate=25:duration=12",
             "-f", "lavfi", "-i", "sine=frequency=330:duration=12",
             "-i", str(meta),
             "-map", "0:v", "-map", "1:a", "-map_metadata", "2", "-map_chapters", "2",
             "-c:v", "libx264", "-preset", "ultrafast", "-pix_fmt", "yuv420p",
             "-c:a", "aac", "-shortest", str(clip)],
            capture_output=True, text=True)
        if result.returncode != 0 or not clip.exists():
            raise SystemExit("ffmpeg could not generate the test clip: " + result.stderr)
        (media / "smoke.en.srt").write_text(
            "1\n00:00:00,500 --> 00:00:02,500\nFirst subtitle line\n\n"
            "2\n00:00:03,000 --> 00:00:05,000\nSecond subtitle line\n"
        )
        return str(clip)

    def new_root(self, name):
        self.app_counter += 1
        d = self.root / f"{self.app_counter:02d}-{name}"
        (d / "config" / "nyshale-videos").mkdir(parents=True, exist_ok=True)
        (d / "run").mkdir(exist_ok=True)
        os.chmod(d / "run", 0o700)
        return d


class App:
    def __init__(self, harness, name, prefs=None, mpv_conf=None, extra_args=None):
        self.h = harness
        self.root = harness.new_root(name)
        cfg = self.root / "config" / "nyshale-videos" / "videos.ini"
        lines = ["[Prefs]"]
        for key, value in (prefs or {}).items():
            lines.append(f"{key}={str(value).lower() if isinstance(value, bool) else value}")
        cfg.write_text("\n".join(lines) + "\n")
        if mpv_conf is not None:
            mpv_dir = self.root / "config" / "nyshale-videos"
            mpv_dir.mkdir(parents=True, exist_ok=True)
            (mpv_dir / "mpv.conf").write_text(mpv_conf)
        self.state_path = self.root / "state.json"
        env = dict(os.environ)
        env.update({
            "NYSHALE_VIDEOS_HOME": str(self.root),
            "HOME": str(self.root),
            "XDG_CONFIG_HOME": str(self.root / "config"),
            "XDG_DATA_HOME": str(harness.root / "data"),
            "XDG_CACHE_HOME": str(harness.root / "cache"),
            "XDG_RUNTIME_DIR": str(self.root / "run"),
            "USER": f"uitest{os.getpid()}{harness.app_counter}",
            "LIBGL_ALWAYS_SOFTWARE": "1",
            "QT_QPA_PLATFORM": "xcb",
            "NYSHALE_VIDEOS_STATE_FILE": str(self.state_path),
            "NYSHALE_VIDEOS_PREVIEW_PAUSE": "1",
            "NYSHALE_VIDEOS_PREVIEW_SEEK": "2.0",
            "QT_LOGGING_RULES": "*.debug=false",
        })
        self.log_path = self.root / "app.log"
        self.log = open(self.log_path, "w")
        args = [BIN] + (extra_args if extra_args is not None else [harness.video])
        self.proc = subprocess.Popen(args, env=env, stdout=self.log, stderr=subprocess.STDOUT)
        self.wid = harness.wait_until(lambda: self.find_window(), timeout=6.0)
        if not self.wid:
            raise RuntimeError("window did not appear; log:\n" + self.log_path.read_text()[-2000:])

    def find_window(self):
        if self.proc.poll() is not None:
            return None
        out = subprocess.run(["xdotool", "search", "--onlyvisible", "--pid", str(self.proc.pid)],
                             capture_output=True, text=True).stdout.split()
        return out[0] if out else None

    def state(self):
        return json.loads(self.state_path.read_text())

    def wait(self, predicate, desc, timeout=4.0):
        result = self.h.wait_until(lambda: (lambda s: s if predicate(s) else None)(self.state()), timeout=timeout)
        if not result:
            detail = ""
            try:
                s = self.state()
                detail = f"player={s.get('player', {}).get('playing')}/{s.get('player', {}).get('loaded')} pos={s.get('player', {}).get('position')} ui={s.get('ui')} view={s.get('view')}"
            except Exception as exc:  # pragma: no cover
                detail = f"no state: {exc}"
            self.h.expect("wait: " + desc, False, detail[:600])
            return self.state()
        self.h.expect(desc, True)
        return result

    def wait_loaded(self):
        s = self.wait(lambda s: s["player"]["loaded"] and s["player"]["path"].endswith("smoke.mkv")
                      and (not s["player"]["playing"]) and 1.4 <= s["player"]["position"] <= 2.6,
                      "clip loaded, paused at ~2s", timeout=8.0)
        return s

    def focus(self):
        subprocess.run(["xdotool", "windowfocus", "--sync", self.wid], capture_output=True)
        subprocess.run(["xdotool", "windowraise", self.wid], capture_output=True)
        time.sleep(0.05)

    def key(self, keys, settle=0.15):
        self.focus()
        subprocess.run(["xdotool", "key", "--clearmodifiers", keys], capture_output=True)
        time.sleep(settle)

    def move(self, x, y):
        self.focus()
        subprocess.run(["xdotool", "mousemove", "--window", self.wid, str(int(x)), str(int(y))],
                       capture_output=True)
        time.sleep(0.05)

    def click(self, x, y, button=1, repeat=1, delay=70, settle=0.12):
        self.move(x, y)
        subprocess.run(["xdotool", "click", "--repeat", str(repeat), "--delay", str(delay), str(button)],
                       capture_output=True)
        time.sleep(settle)

    def resize(self, width, height):
        subprocess.run(["xdotool", "windowsize", self.wid, str(int(width)), str(int(height))],
                       capture_output=True)
        time.sleep(0.15)

    def close_window_by_button(self):
        s = self.state()
        self.click(s["window"]["width"] - 18, 20, settle=0.2)
        try:
            code = self.proc.wait(timeout=4)
        except subprocess.TimeoutExpired:
            self.h.expect("close button closes the app", False, "process still running")
            self.kill()
            return
        self.h.expect("close button closes the app", code == 0, f"exit code {code}")

    def kill(self):
        if self.proc.poll() is None:
            self.proc.terminate()
            try:
                self.proc.wait(timeout=2)
            except subprocess.TimeoutExpired:
                self.proc.kill()
                self.proc.wait(timeout=2)
        self.log.close()


def check_errors(h, app, name):
    log = app.log_path.read_text(errors="replace")
    bad = [line for line in log.splitlines()
           if any(token in line for token in ("ReferenceError", "TypeError", "failed to load component", "is not a type"))]
    h.expect(f"{name}: no QML errors in log", not bad, bad[0][:200] if bad else "")


def scenario_core_shortcuts_and_ui(h):
    print("\n== Scenario 1: shortcuts, mouse, panels, sheets, window controls ==")
    app = App(h, "core", prefs={
        "rightSidebarOpen": False, "leftSidebarOpen": False,
        "seekStep": 7, "volumeStep": 3, "wheelSeekStep": 4,
        "edgeToEdge": True,
    })
    try:
        s = app.wait_loaded()
        p, ui, view, win = s["player"], s["ui"], s["view"], s["window"]
        h.expect("starts paused at preview position", 1.4 <= p["position"] <= 2.6 and not p["playing"], str(p["position"]))
        h.expect("video metadata loaded", p["videoWidth"] == 640 and p["videoHeight"] == 360, f"{p['videoWidth']}x{p['videoHeight']}")
        h.expect("chapters read from the file", p["chapters"] == 2, str(p["chapters"]))
        h.expect("local subtitle beside video auto-loaded", p["subtitleTracks"] >= 1 and p["subtitleTrack"] > 0, str(p))
        h.expect("media title and artist", p["mediaTitle"] == "UI Smoke Clip", p["mediaTitle"])
        h.expect("right sidebar starts closed (pref persisted)", not ui["rightOpen"] and not view["rightSidebarVisible"], str(ui["rightOpen"]))
        h.expect("floating OSC shown while paused", view["oscFloatingVisible"] and not view["oscTopVisible"], str(view))
        h.expect("window starts 1360x800", win["width"] == 1360 and win["height"] == 800, str(win))

        # Space: play / pause
        app.key("space", 0.3)
        app.wait(lambda x: x["player"]["playing"], "Space starts playback")
        app.key("space", 0.3)
        app.wait(lambda x: not x["player"]["playing"], "Space pauses playback")

        # Seek step (7s) with arrow keys
        s = app.state()
        pos0 = s["player"]["position"]
        app.key("Right", 0.35)
        s = app.wait(lambda x: abs(x["player"]["position"] - pos0 - 7.0) < 0.7, "Right seeks forward by seekStep=7")
        pos1 = s["player"]["position"]
        app.key("Left", 0.35)
        app.wait(lambda x: abs(x["player"]["position"] - (pos1 - 7.0)) < 0.7, "Left seeks back by seekStep=7")

        # Volume step (3%), Alt ±1%, mute
        app.key("Down", 0.25)
        app.wait(lambda x: x["player"]["volume"] == 97, "Down lowers volume by volumeStep=3")
        app.key("Down", 0.25)
        app.wait(lambda x: x["player"]["volume"] == 94, "Down again to 94")
        app.key("Up", 0.25)
        app.wait(lambda x: x["player"]["volume"] == 97, "Up raises volume by 3")
        app.key("alt+Down", 0.25)
        app.wait(lambda x: x["player"]["volume"] == 96, "Alt+Down lowers volume by 1")
        app.key("alt+Up", 0.25)
        app.wait(lambda x: x["player"]["volume"] == 97, "Alt+Up raises volume by 1")
        app.key("m", 0.25)
        app.wait(lambda x: x["player"]["muted"], "M mutes")
        app.key("m", 0.25)
        app.wait(lambda x: not x["player"]["muted"], "M unmutes")

        # Speed
        app.key("bracketright", 0.25)
        app.wait(lambda x: abs(x["player"]["speed"] - 1.25) < 0.01, "] speeds up to 1.25x")
        app.key("bracketleft", 0.25)
        app.wait(lambda x: abs(x["player"]["speed"] - 1.0) < 0.01, "[ slows down to 1x")
        app.key("bracketright", 0.2)
        app.key("bracketright", 0.25)
        app.wait(lambda x: abs(x["player"]["speed"] - 1.5) < 0.01, "] twice reaches 1.5x")
        app.key("backslash", 0.25)
        app.wait(lambda x: abs(x["player"]["speed"] - 1.0) < 0.01, "\\ resets speed to 1x")

        # Subtitle cycling
        s = app.state()
        sub0 = s["player"]["subtitleTrack"]
        app.key("c", 0.35)
        app.wait(lambda x: x["player"]["subtitleTrack"] != sub0, "C cycles subtitle track")
        app.key("c", 0.35)
        app.wait(lambda x: x["player"]["subtitleTrack"] == sub0, "C cycles back to the first track")

        # Frame stepping (Alt+Left / Alt+Right)
        s = app.state()
        fpos = s["player"]["position"]
        app.key("alt+Right", 0.45)
        s = app.wait(lambda x: x["player"]["position"] > fpos + 0.02, "Alt+Right steps one frame forward")
        fpos2 = s["player"]["position"]
        app.key("alt+Left", 0.45)
        app.wait(lambda x: abs(x["player"]["position"] - fpos) < 0.06, "Alt+Left steps one frame back")
        h.expect("frame step is about one frame (1/25 s)", 0.02 <= (fpos2 - fpos) <= 0.12, f"{fpos2 - fpos:.3f}")

        # Subtitle seek (Shift+Left / Shift+Right)
        app.key("shift+Right", 0.35)
        app.wait(lambda x: x["ui"]["osdText"] == "Next subtitle", "Shift+Right seeks to the next subtitle")
        app.key("shift+Left", 0.35)
        app.wait(lambda x: x["ui"]["osdText"] == "Previous subtitle", "Shift+Left seeks to the previous subtitle")

        # Screenshot (Ctrl+S) shows a toast notice
        app.key("ctrl+s", 0.45)
        app.wait(lambda x: "Screenshot saved" in x["ui"]["toastText"], "Ctrl+S takes a screenshot and confirms it", timeout=3.0)

        # Open URL sheet (Ctrl+Shift+O)
        app.key("ctrl+shift+O", 0.35)
        app.wait(lambda x: x["ui"]["urlDialogOpen"] and x["view"]["urlVisible"], "Ctrl+Shift+O opens the Open URL sheet")
        app.key("Escape", 0.3)
        app.wait(lambda x: not x["ui"]["urlDialogOpen"], "Esc closes the Open URL sheet")

        # Loops
        app.key("l", 0.25)
        app.wait(lambda x: x["player"]["loopFile"], "L toggles Loop file")
        app.key("shift+l", 0.25)
        app.wait(lambda x: x["player"]["loopPlaylist"], "Shift+L toggles Loop playlist")
        app.key("l", 0.25)
        app.wait(lambda x: not x["player"]["loopFile"], "L toggles Loop file off")
        app.key("shift+l", 0.25)
        app.wait(lambda x: not x["player"]["loopPlaylist"], "Shift+L toggles Loop playlist off")

        # Sidebars (S, B, I)
        app.key("s", 0.3)
        app.wait(lambda x: x["ui"]["rightOpen"] and x["view"]["rightSidebarVisible"] and x["view"]["rightSidebarFloating"],
                 "S opens the floating settings sidebar")
        app.key("s", 0.3)
        app.wait(lambda x: not x["ui"]["rightOpen"] and not x["view"]["rightSidebarVisible"],
                 "S closes the settings sidebar")
        app.key("b", 0.3)
        app.wait(lambda x: x["ui"]["leftOpen"] and x["ui"]["leftTab"] == "playlist"
                 and x["view"]["playlistSidebarVisible"] and x["view"]["playlistSidebarFloating"],
                 "B opens the floating playlist sidebar")
        app.key("b", 0.3)
        app.wait(lambda x: not x["ui"]["leftOpen"] and not x["view"]["playlistSidebarVisible"],
                 "B closes the playlist sidebar")
        app.key("i", 0.3)
        app.wait(lambda x: x["ui"]["inspectorOpen"] and x["view"]["inspectorVisible"]
                 and x["view"]["dockedMode"] and x["view"]["leftColWidth"] == 384,
                 "I opens the docked inspector")
        app.key("i", 0.3)
        app.wait(lambda x: not x["ui"]["inspectorOpen"] and not x["view"]["dockedMode"] and x["view"]["leftColWidth"] == 0,
                 "I closes the inspector and returns to edge-to-edge")

        # Sheets: G (online subtitles), ? (shortcuts), Ctrl+, (settings)
        app.key("g", 0.3)
        app.wait(lambda x: x["ui"]["subtitleSearchOpen"] and x["view"]["subtitlesearchVisible"],
                 "G opens the online subtitle search sheet")
        app.key("Escape", 0.3)
        app.wait(lambda x: not x["ui"]["subtitleSearchOpen"] and not x["view"]["subtitlesearchVisible"],
                 "Esc closes the subtitle search sheet")
        app.key("question", 0.3)
        app.wait(lambda x: x["ui"]["shortcutsOpen"] and x["view"]["shortcutsVisible"],
                 "? opens the shortcut cheat sheet")
        app.key("Escape", 0.3)
        app.wait(lambda x: not x["ui"]["shortcutsOpen"], "Esc closes the cheat sheet")
        app.key("ctrl+comma", 0.35)
        app.wait(lambda x: x["ui"]["settingsOpen"] and x["view"]["settingsVisible"],
                 "Ctrl+, opens Settings")
        app.key("Escape", 0.3)
        app.wait(lambda x: not x["ui"]["settingsOpen"] and not x["view"]["settingsVisible"],
                 "Esc closes Settings")

        # Music Mode (T, Space inside Music Mode)
        app.key("t", 0.35)
        app.wait(lambda x: x["ui"]["musicMode"] and x["view"]["musicModeVisible"] and not x["view"]["stageVisible"],
                 "T enters Music Mode")
        app.key("space", 0.35)
        app.wait(lambda x: x["player"]["playing"], "Space plays in Music Mode")
        app.key("space", 0.35)
        app.wait(lambda x: not x["player"]["playing"], "Space pauses in Music Mode")
        app.key("t", 0.35)
        app.wait(lambda x: not x["ui"]["musicMode"] and x["view"]["stageVisible"],
                 "T leaves Music Mode")

        # Picture in picture (Ctrl+P)
        app.key("ctrl+p", 0.5)
        app.wait(lambda x: x["ui"]["pip"] and x["window"]["width"] < 700 and not x["view"]["titleBarVisible"],
                 "Ctrl+P enters picture in picture and shrinks the window")
        app.key("ctrl+p", 0.6)
        app.wait(lambda x: not x["ui"]["pip"] and x["window"]["width"] == 1360 and x["window"]["height"] == 800,
                 "Ctrl+P leaves picture in picture and restores the window")

        # Full screen (F and Ctrl+F)
        app.key("f", 0.4)
        app.wait(lambda x: x["ui"]["fullscreen"], "F enters full screen")
        app.key("ctrl+f", 0.5)
        app.wait(lambda x: not x["ui"]["fullscreen"] and x["window"]["width"] == 1360,
                 "Ctrl+F leaves full screen and restores the window")
        app.key("ctrl+f", 0.4)
        app.wait(lambda x: x["ui"]["fullscreen"], "Ctrl+F enters full screen")
        app.key("f", 0.5)
        app.wait(lambda x: not x["ui"]["fullscreen"] and x["window"]["width"] == 1360,
                 "F leaves full screen and restores the window")

        # Right-click context menu
        app.click(300, 300, button=3, settle=0.3)
        app.wait(lambda x: x["ui"]["contextMenuOpen"] and x["view"]["contextVisible"],
                 "right click opens the context menu")
        app.key("Escape", 0.3)
        app.wait(lambda x: not x["ui"]["contextMenuOpen"], "Esc closes the context menu")

        # Single click play/pause (default singleClick=playPause)
        app.click(300, 300, settle=0.1)
        app.wait(lambda x: x["player"]["playing"], "single click plays (singleClick=playPause)")
        time.sleep(0.55)  # several separate clicks, not a double click
        app.click(300, 300, settle=0.1)
        app.wait(lambda x: not x["player"]["playing"], "single click pauses")

        # Double click full screen (default doubleClick=fullscreen)
        app.click(300, 300, repeat=2, delay=80, settle=0.35)
        app.wait(lambda x: x["ui"]["fullscreen"], "double click toggles full screen (doubleClick=fullscreen)")
        app.key("f", 0.5)
        app.wait(lambda x: not x["ui"]["fullscreen"] and x["window"]["width"] == 1360 and x["window"]["height"] == 800,
                 "leaving full screen restores the window")

        # Floating OSC play button at the foot of the picture
        time.sleep(0.3)  # let the window settle after leaving full screen
        app.click(680, 718, settle=0.1)
        app.wait(lambda x: x["player"]["playing"], "OSC play button plays the paused video")
        time.sleep(0.55)
        app.click(680, 718, settle=0.1)
        app.wait(lambda x: not x["player"]["playing"], "OSC play button pauses again")

        # Title bar sidebar toggle (third toggle from the right, before the window buttons)
        app.click(1230, 20, settle=0.3)
        app.wait(lambda x: x["ui"]["rightOpen"] and x["view"]["rightSidebarVisible"],
                 "title bar sidebar toggle opens the settings sidebar")
        time.sleep(0.55)
        app.click(1230, 20, settle=0.3)
        app.wait(lambda x: not x["ui"]["rightOpen"] and not x["view"]["rightSidebarVisible"],
                 "title bar sidebar toggle closes the sidebar")

        # Scroll wheel: volume step (-3) and OSD
        s = app.state()
        vol0 = s["player"]["volume"]
        app.click(400, 300, button=5, settle=0.15)
        s = app.wait(lambda x: x["player"]["volume"] == max(0, vol0 - 3), "wheel down lowers volume by volumeStep=3")
        h.expect("wheel volume change shows OSD", s["ui"]["osdVisible"] and "Volume" in s["ui"]["osdText"], s["ui"]["osdText"])
        app.wait(lambda x: not x["ui"]["osdVisible"], "OSD hides after a moment", timeout=3.0)
        app.click(400, 300, button=4, settle=0.15)
        app.wait(lambda x: x["player"]["volume"] == vol0, "wheel up raises volume by volumeStep=3")

        # Esc closes the video and returns to the welcome library
        app.key("Escape", 0.4)
        app.wait(lambda x: x["player"]["path"] == "" and x["view"]["welcomeVisible"] and not x["view"]["stageVisible"],
                 "Esc closes the video and shows the welcome library")
        check_errors(h, app, "scenario 1")

        # Window close button
        app.close_window_by_button()
    finally:
        app.kill()


def scenario_mouse_prefs(h):
    print("\n== Scenario 2: mouse prefs, OSD switch, plugin switch, auto-hide ==")
    app = App(h, "mouse", prefs={
        "rightSidebarOpen": False, "leftSidebarOpen": False,
        "singleClick": "toggleControls", "doubleClick": "playPause",
        "scrollAction": "seek", "wheelSeekStep": 4,
        "showOsd": False, "pluginMusicMode": False,
    })
    try:
        s = app.wait_loaded()
        pos0 = s["player"]["position"]

        # scrollAction=seek
        app.click(300, 300, button=4, settle=0.35)
        s = app.wait(lambda x: abs(x["player"]["position"] - pos0 - 4.0) < 0.8,
                     "wheel seeks forward by wheelSeekStep=4 (scrollAction=seek)")
        h.expect("showOsd=false suppresses the OSD", not s["ui"]["osdVisible"], s["ui"]["osdText"])
        pos1 = s["player"]["position"]
        app.click(300, 300, button=5, settle=0.35)
        app.wait(lambda x: abs(x["player"]["position"] - (pos1 - 4.0)) < 0.8,
                 "wheel down seeks back by 4")

        # doubleClick=playPause
        app.click(300, 300, repeat=2, delay=80, settle=0.35)
        app.wait(lambda x: x["player"]["playing"], "double click plays (doubleClick=playPause)")
        h.expect("double click does not enter full screen", not app.state()["ui"]["fullscreen"])
        time.sleep(0.55)
        app.click(300, 300, repeat=2, delay=80, settle=0.35)
        app.wait(lambda x: not x["player"]["playing"], "double click pauses again")

        # singleClick=toggleControls + automatic hiding while playing
        app.key("space", 0.3)
        app.wait(lambda x: x["player"]["playing"], "Space plays before auto-hide test")
        app.wait(lambda x: not x["view"]["chromeShown"], "controls hide after 3 seconds of playback", timeout=5.0)
        app.click(300, 300, settle=0.35)
        s = app.wait(lambda x: x["view"]["pinnedChrome"] and x["view"]["chromeShown"],
                     "single click pins the controls (singleClick=toggleControls)")
        h.expect("single click toggling controls does not pause", s["player"]["playing"], "")
        time.sleep(0.55)
        app.click(300, 300, settle=0.35)
        app.wait(lambda x: not x["view"]["pinnedChrome"], "single click unpins the controls")
        app.wait(lambda x: not x["view"]["chromeShown"], "controls hide again after unpinning", timeout=5.0)
        app.key("space", 0.3)
        app.wait(lambda x: not x["player"]["playing"], "Space pauses")

        # pluginMusicMode=false blocks T
        app.key("t", 0.35)
        s = app.state()
        h.expect("pluginMusicMode=false keeps Music Mode off", not s["ui"]["musicMode"] and not s["view"]["musicModeVisible"], str(s["ui"]["musicMode"]))

        check_errors(h, app, "scenario 2")
        app.kill()
    finally:
        app.kill()


def scenario_docked_layout(h):
    print("\n== Scenario 3: Edge-to-Edge Video off, sidebar sides, docked columns ==")
    app = App(h, "docked", prefs={
        "edgeToEdge": False, "settingsSide": "left", "playlistSide": "right",
        "rightSidebarOpen": True, "leftSidebarOpen": False, "rightSidebarTab": "video",
        "sidebarWidth": 400,
    })
    try:
        s = app.wait_loaded()
        v = s["view"]
        h.expect("edgeToEdge=false docks the settings sidebar as a column",
                 v["dockedMode"] and v["rightSidebarVisible"] and not v["rightSidebarFloating"],
                 str(v))
        h.expect("settingsSide=left + sidebarWidth=400 place the docked sidebar on the left",
                 v["leftColWidth"] == 400 and v["rightColWidth"] == 0, f"{v['leftColWidth']}/{v['rightColWidth']}")
        h.expect("title bar stays above the picture column", v["titleBarVisible"], "")

        app.key("b", 0.35)
        v = app.wait(lambda x: x["ui"]["leftOpen"], "B opens the playlist sidebar")["view"]
        h.expect("playlistSide=right docks the playlist as a right column",
                 v["playlistSidebarVisible"] and not v["playlistSidebarFloating"]
                 and v["leftColWidth"] == 400 and v["rightColWidth"] == 328,
                 f"left={v['leftColWidth']} right={v['rightColWidth']} floating={v['playlistSidebarFloating']}")
        app.key("b", 0.35)
        app.wait(lambda x: not x["ui"]["leftOpen"], "B closes the playlist column")

        app.key("i", 0.35)
        v = app.wait(lambda x: x["ui"]["inspectorOpen"], "I opens the inspector in docked mode")["view"]
        h.expect("inspector column adds 384 px on the left next to the settings column",
                 v["inspectorVisible"] and v["leftColWidth"] == 384 + 400 and v["rightColWidth"] == 0,
                 f"left={v['leftColWidth']} inspector={v['inspectorVisible']}")
        app.key("i", 0.35)
        app.wait(lambda x: not x["ui"]["inspectorOpen"] and x["view"]["leftColWidth"] == 400,
                 "closing the inspector restores the settings column width")

        check_errors(h, app, "scenario 3")
        app.key("Escape", 0.4)
        app.wait(lambda x: x["view"]["welcomeVisible"], "Esc returns to the library")
        app.close_window_by_button()
    finally:
        app.kill()


def scenario_aspect_and_osc_layout(h):
    print("\n== Scenario 4: Lock Window Aspect Ratio, Top OSC, light theme, no Liquid Glass ==")
    app = App(h, "aspect", prefs={
        "rightSidebarOpen": False, "leftSidebarOpen": False,
        "lockAspectRatio": True, "oscPosition": "top", "compactInterface": True,
        "theme": "light", "liquidOsc": False, "liquidSidebar": False, "liquidOsd": False,
    })
    try:
        app.wait_loaded()
        # 640x360 (16:9) + 40 px title bar: 1360 wide -> 765 + 40 = 805 high.
        s = app.wait(lambda x: x["player"]["videoWidth"] == 640 and x["window"]["height"] == 805,
                     "lockAspectRatio adjusts the 1360-wide window to the 16:9 video (height 805)", timeout=5.0)
        h.expect("Top OSC layout is shown", s["view"]["oscTopVisible"] and not s["view"]["oscFloatingVisible"] and not s["view"]["oscBottomVisible"], str(s["view"]))

        # Width-only resize through X: height must follow.
        app.resize(1000, 805)
        s = app.wait(lambda x: x["window"]["width"] == 1000 and abs(x["window"]["height"] - 603) <= 2,
                     "width change keeps the video aspect ratio (1000 -> 603 high)", timeout=3.0)
        h.expect("aspect lock after width resize", s["window"]["width"] == 1000 and abs(s["window"]["height"] - 603) <= 2,
                 str(s["window"]))

        # Height-only resize: width must follow.
        app.resize(1000, 500)
        s = app.wait(lambda x: x["window"]["height"] == 500 and abs(x["window"]["width"] - 818) <= 2,
                     "height change keeps the video aspect ratio (500 -> 818 wide)", timeout=3.0)
        h.expect("aspect lock after height resize", s["window"]["height"] == 500 and abs(s["window"]["width"] - 818) <= 2,
                 str(s["window"]))

        check_errors(h, app, "scenario 4")
        app.key("Escape", 0.4)
        app.wait(lambda x: x["view"]["welcomeVisible"], "Esc returns to the library")
        app.close_window_by_button()
    finally:
        app.kill()


def scenario_bottom_osc_and_mpv_config(h):
    print("\n== Scenario 5: Bottom OSC layout, useMpvConfig loading mpv.conf ==")
    # useMpvConfig on: mpv.conf in the app's config folder is honoured.
    app = App(h, "mpvconf-on", prefs={"rightSidebarOpen": False, "leftSidebarOpen": False, "useMpvConfig": True},
              mpv_conf="sub-bold=yes\n")
    try:
        s = app.wait_loaded()
        h.expect("useMpvConfig=true loads mpv.conf (sub-bold=yes)", s["mpv"]["subBold"] == "yes", str(s["mpv"]))
        check_errors(h, app, "scenario 5a")
    finally:
        app.kill()

    # Same folder and mpv.conf, but the switch is off.
    app = App(h, "mpvconf-off", prefs={"rightSidebarOpen": False, "leftSidebarOpen": False, "useMpvConfig": False},
              mpv_conf="sub-bold=yes\n")
    try:
        s = app.wait_loaded()
        h.expect("useMpvConfig=false ignores mpv.conf (sub-bold=no)", s["mpv"]["subBold"] == "no", str(s["mpv"]))
        check_errors(h, app, "scenario 5b")
    finally:
        app.kill()

    # Bottom OSC.
    app = App(h, "osc-bottom", prefs={"rightSidebarOpen": False, "leftSidebarOpen": False, "oscPosition": "bottom"})
    try:
        s = app.wait_loaded()
        v = s["view"]
        h.expect("Bottom OSC layout is shown", v["oscBottomVisible"] and not v["oscTopVisible"] and not v["oscFloatingVisible"], str(v))
        check_errors(h, app, "scenario 5c")
    finally:
        app.kill()


def scenario_layout_and_fit_window(h):
    print("\n== Scenario 6: floating Layout sidebar and Fit Window to Video ==")
    app = App(h, "layout", prefs={
        "rightSidebarOpen": True, "leftSidebarOpen": False,
        "rightSidebarTab": "layout", "edgeToEdge": True, "lockAspectRatio": False,
    })
    try:
        s = app.wait_loaded()
        v = s["view"]
        h.expect("Layout pane opens as the floating settings sidebar",
                 v["rightSidebarVisible"] and v["rightSidebarFloating"] and not v["dockedMode"]
                 and s["ui"]["rightTab"] == "layout" and v["leftColWidth"] == 0,
                 str(v))
        h.expect("window starts 1360x800", s["window"]["width"] == 1360 and s["window"]["height"] == 800, str(s["window"]))
        # "Fit Window to Video" button in the Layout pane (centre x ~1166, y ~453 at 1360x800).
        app.click(1166, 453, settle=0.4)
        s = app.wait(lambda x: x["window"]["width"] == 1360 and x["window"]["height"] == 805,
                     "Fit Window to Video sizes the window to the 16:9 video (1360x805)", timeout=3.0)
        h.expect("Fit Window to Video result", s["window"]["width"] == 1360 and s["window"]["height"] == 805, str(s["window"]))
        check_errors(h, app, "scenario 6")
        app.kill()
    finally:
        app.kill()


def main():
    if not os.path.exists(BIN):
        raise SystemExit(f"binary not found: {BIN}")
    if not os.environ.get("DISPLAY"):
        raise SystemExit("run this under Xvfb, e.g. xvfb-run -a python3 tests/ui_smoke.py <binary>")
    h = Harness()
    print(f"UI smoke root: {h.root}")
    try:
        scenario_core_shortcuts_and_ui(h)
        scenario_mouse_prefs(h)
        scenario_docked_layout(h)
        scenario_aspect_and_osc_layout(h)
        scenario_bottom_osc_and_mpv_config(h)
        scenario_layout_and_fit_window(h)
    finally:
        if not h.failures:
            shutil.rmtree(h.root, ignore_errors=True)
    print(f"\nTotals: {h.checks - len(h.failures)} passed, {len(h.failures)} failed, {h.checks} checks")
    if h.failures:
        print("Failed checks:")
        for name in h.failures:
            print(" -", name)
        sys.exit(1)


if __name__ == "__main__":
    main()
