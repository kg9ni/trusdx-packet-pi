#!/usr/bin/env python3
"""
Thin KG9NI-5 station admin HTTP server for Safari on iPhone hotspot.

- Serves admin/index.html
- JSON API that shells out to package scripts (select-modem, tx-guard, etc.)
- HTTP Basic auth using BPQ_WEB_USER / BPQ_WEB_PASSWORD from secrets.env
- Bind default 0.0.0.0:9090 — intend local/hotspot only (firewall OPEN)

NOT TESTED on Ernie's Pi. Stdlib only (no pip deps).
"""
from __future__ import annotations

import base64
import json
import os
import secrets as secretslib
import subprocess
import sys
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse

ROOT = Path(__file__).resolve().parent.parent
ADMIN_DIR = Path(__file__).resolve().parent
SCRIPTS = ROOT / "scripts"
SECRETS = Path(os.environ.get("SECRETS_FILE", ROOT / "config" / "secrets.env"))
STATE_DIR = Path(os.environ.get("STATE_DIR", Path.home() / "kg9ni5-station-state"))
HOST = os.environ.get("ADMIN_BIND", "0.0.0.0")
PORT = int(os.environ.get("ADMIN_PORT", "9090"))
BPQ_WEB_BASE = os.environ.get("BPQ_WEB_BASE", "http://127.0.0.1:8080")
NOVNC_URL = os.environ.get("NOVNC_URL", "http://127.0.0.1:6080/vnc.html")


def load_secrets() -> dict[str, str]:
    out: dict[str, str] = {}
    if not SECRETS.is_file():
        return out
    for line in SECRETS.read_text(encoding="utf-8", errors="replace").splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        k, _, v = line.partition("=")
        out[k.strip()] = v.strip().strip("'").strip('"')
    return out


SECRETS_MAP = load_secrets()
AUTH_USER = SECRETS_MAP.get("BPQ_WEB_USER") or os.environ.get("BPQ_WEB_USER") or ""
AUTH_PASS = SECRETS_MAP.get("BPQ_WEB_PASSWORD") or os.environ.get("BPQ_WEB_PASSWORD") or ""


def run_script(args: list[str], timeout: int = 120) -> tuple[int, str]:
    try:
        p = subprocess.run(
            args,
            cwd=str(ROOT),
            capture_output=True,
            text=True,
            timeout=timeout,
            env={**os.environ, "STATE_DIR": str(STATE_DIR), "BPQ_WEB_BASE": BPQ_WEB_BASE, "NOVNC_URL": NOVNC_URL},
        )
        text = (p.stdout or "") + (("\n" + p.stderr) if p.stderr else "")
        return p.returncode, text.strip()
    except subprocess.TimeoutExpired:
        return 124, "ERROR: command timed out"
    except OSError as e:
        return 1, f"ERROR: {e}"


def parse_kv(text: str) -> dict[str, str]:
    d: dict[str, str] = {}
    for line in text.splitlines():
        if "=" in line:
            k, _, v = line.partition("=")
            d[k.strip()] = v.strip()
    return d


def status_payload() -> dict:
    code, out = run_script([str(SCRIPTS / "admin-status.sh")], timeout=30)
    kv = parse_kv(out) if code == 0 else {"error": out or f"exit {code}"}
    # Phone-friendly absolute-ish links: UI rewrites host from window.location
    kv.setdefault("bpq_base", BPQ_WEB_BASE)
    kv.setdefault("novnc_url", NOVNC_URL)
    kv["ok"] = code == 0
    return kv


ALLOWED_MODEMS = {"stop", "direwolf", "qtsoundmodem", "mercury", "opennmsmodem"}
ALLOWED_DIGI = {"wsjtx", "fldigi", "js8call"}


class AdminHandler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(ADMIN_DIR), **kwargs)

    def log_message(self, fmt: str, *args) -> None:
        sys.stderr.write("%s - %s\n" % (self.address_string(), fmt % args))

    def _unauthorized(self) -> None:
        self.send_response(401)
        self.send_header("WWW-Authenticate", 'Basic realm="KG9NI-5 station admin"')
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.end_headers()
        self.wfile.write(b"Authentication required\n")

    def check_auth(self) -> bool:
        if not AUTH_USER or not AUTH_PASS:
            self.send_response(503)
            self.send_header("Content-Type", "text/plain; charset=utf-8")
            self.end_headers()
            self.wfile.write(
                b"Admin auth not configured: set BPQ_WEB_USER and BPQ_WEB_PASSWORD in config/secrets.env\n"
            )
            return False
        hdr = self.headers.get("Authorization", "")
        if not hdr.startswith("Basic "):
            self._unauthorized()
            return False
        try:
            raw = base64.b64decode(hdr.split(" ", 1)[1].strip()).decode("utf-8")
            user, _, pwd = raw.partition(":")
        except Exception:
            self._unauthorized()
            return False
        if not (
            secretslib.compare_digest(user, AUTH_USER)
            and secretslib.compare_digest(pwd, AUTH_PASS)
        ):
            self._unauthorized()
            return False
        return True

    def _json(self, code: int, obj: dict) -> None:
        body = json.dumps(obj, indent=2).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self) -> None:
        if not self.check_auth():
            return
        path = urlparse(self.path).path
        if path in ("/", "/index.html"):
            return super().do_GET()
        if path == "/api/status":
            return self._json(200, status_payload())
        if path == "/api/links":
            # Stock LinBPQ HTMLPages names vary; these are common entry points.
            return self._json(
                200,
                {
                    "bpq_home": "/",
                    "bpq_terminal": "/",  # use Node / Terminal from BPQ menu; path varies
                    "bpq_mail": "/WebMail/",
                    "bpq_mail_mgmt": "/Mail/",
                    "bpq_edit_config": "/EditConfig.html",
                    "note": "LinBPQ HTML paths depend on HTMLPages.zip; open Home then use BPQ menus if a link 404s.",
                },
            )
        if path.startswith("/api/"):
            return self._json(404, {"ok": False, "error": "unknown API"})
        return super().do_GET()

    def do_POST(self) -> None:
        if not self.check_auth():
            return
        path = urlparse(self.path).path
        length = int(self.headers.get("Content-Length", "0") or 0)
        raw = self.rfile.read(length) if length else b""
        ctype = self.headers.get("Content-Type", "")
        data: dict = {}
        if "application/json" in ctype:
            try:
                data = json.loads(raw.decode("utf-8") or "{}")
            except json.JSONDecodeError:
                return self._json(400, {"ok": False, "error": "bad JSON"})
        else:
            qs = parse_qs(raw.decode("utf-8", errors="replace"))
            data = {k: (v[0] if v else "") for k, v in qs.items()}

        if path == "/api/mode":
            # Mutually exclusive: packet | digi:wsjtx|fldigi|js8call | idle
            mode = str(data.get("mode", "")).strip()
            if mode == "packet":
                code, out = run_script([str(SCRIPTS / "station-mode.sh"), "packet"], timeout=180)
            elif mode == "idle":
                code, out = run_script([str(SCRIPTS / "station-mode.sh"), "idle"], timeout=120)
            elif mode.startswith("digi:"):
                app = mode.split(":", 1)[1]
                if app not in ALLOWED_DIGI:
                    return self._json(400, {"ok": False, "error": "bad digi mode"})
                with_flrig = str(data.get("with_flrig", "1")).lower() in ("1", "true", "yes")
                code, out = run_script(
                    ["env", f"WITH_FLRIG={'1' if with_flrig else '0'}", str(SCRIPTS / "station-mode.sh"), "digi", app],
                    timeout=180,
                )
            else:
                return self._json(400, {"ok": False, "error": "mode must be packet, idle, or digi:<app>"})
            return self._json(200 if code == 0 else 500, {"ok": code == 0, "output": out, "status": status_payload()})

        if path == "/api/modem":
            mid = str(data.get("id", "")).strip()
            if mid not in ALLOWED_MODEMS:
                return self._json(400, {"ok": False, "error": "bad modem id"})
            # Ensure packet suite mode before modem switch
            st = status_payload()
            if str(st.get("operating_mode", "")).startswith("digi:"):
                run_script([str(SCRIPTS / "station-mode.sh"), "packet"], timeout=180)
            cmd = [str(SCRIPTS / "select-modem.sh"), "stop" if mid == "stop" else mid]
            code, out = run_script(cmd, timeout=90)
            return self._json(200 if code == 0 else 500, {"ok": code == 0, "output": out, "status": status_payload()})

        if path == "/api/digi/start":
            app = str(data.get("app", "")).strip()
            if app not in ALLOWED_DIGI:
                return self._json(400, {"ok": False, "error": "bad digi app"})
            with_flrig = str(data.get("with_flrig", "1")).lower() in ("1", "true", "yes")
            code, out = run_script(
                ["env", f"WITH_FLRIG={'1' if with_flrig else '0'}", str(SCRIPTS / "station-mode.sh"), "digi", app],
                timeout=180,
            )
            return self._json(200 if code == 0 else 500, {"ok": code == 0, "output": out, "status": status_payload()})

        if path == "/api/digi/stop":
            # Return to packet suite (normal mode)
            code, out = run_script([str(SCRIPTS / "station-mode.sh"), "packet"], timeout=180)
            return self._json(200 if code == 0 else 500, {"ok": code == 0, "output": out, "status": status_payload()})

        if path == "/api/panic":
            code, out = run_script([str(SCRIPTS / "station-mode.sh"), "idle"], timeout=120)
            return self._json(200 if code == 0 else 500, {"ok": code == 0, "output": out, "status": status_payload()})

        if path == "/api/restart":
            code, out = run_script([str(SCRIPTS / "station-mode.sh"), "packet"], timeout=180)
            return self._json(200 if code == 0 else 500, {"ok": code == 0, "output": out, "status": status_payload()})

        if path == "/api/autostart":
            target = str(data.get("target", "")).strip()  # bridge|linbpq|modem
            if target == "modem":
                mid = str(data.get("value", "none")).strip()
                code, out = run_script([str(SCRIPTS / "set-autostart.sh"), "modem", mid], timeout=60)
            else:
                state = str(data.get("value", "")).strip()  # on|off
                if target not in ("bridge", "linbpq") or state not in ("on", "off"):
                    return self._json(400, {"ok": False, "error": "bad autostart args"})
                code, out = run_script([str(SCRIPTS / "set-autostart.sh"), target, state], timeout=60)
            return self._json(200 if code == 0 else 500, {"ok": code == 0, "output": out, "status": status_payload()})

        if path == "/api/novnc/start":
            code, out = run_script([str(SCRIPTS / "start-novnc.sh")], timeout=60)
            return self._json(200 if code == 0 else 500, {"ok": code == 0, "output": out, "status": status_payload()})

        if path == "/api/qttermtcp/start":
            # Packet-suite only — refuse while a digi mode owns the station.
            st = status_payload()
            if str(st.get("operating_mode", "")).startswith("digi:"):
                return self._json(409, {"ok": False, "error": "QtTermTCP only in packet mode", "status": st})
            if st.get("operating_mode") not in ("packet", "unknown"):
                run_script([str(SCRIPTS / "station-mode.sh"), "packet"], timeout=180)
            code, out = run_script([str(SCRIPTS / "start-qttermtcp.sh")], timeout=90)
            return self._json(200 if code == 0 else 500, {"ok": code == 0, "output": out, "status": status_payload()})

        if path == "/api/qttermtcp/stop":
            code, out = run_script(
                ["bash", "-c", f"pf={STATE_DIR}/qttermtcp.pid; "
                 f"if [ -f \"$pf\" ]; then kill \"$(cat \"$pf\")\" 2>/dev/null || true; rm -f \"$pf\"; fi; "
                 "pkill -f '[p]iQtTermTCP' 2>/dev/null || true; echo stopped"],
                timeout=30,
            )
            return self._json(200 if code == 0 else 500, {"ok": code == 0, "output": out, "status": status_payload()})

        return self._json(404, {"ok": False, "error": "unknown API"})


def main() -> int:
    if not AUTH_USER or not AUTH_PASS:
        print("WARNING: BPQ_WEB_USER/PASSWORD empty — server will refuse requests until secrets.env is filled.", file=sys.stderr)
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    httpd = ThreadingHTTPServer((HOST, PORT), AdminHandler)
    print(f"KG9NI-5 admin listening on http://{HOST}:{PORT}/ (auth = BPQ web user from secrets)")
    print(f"package={ROOT}")
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print("\nbye")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
