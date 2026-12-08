#!/usr/bin/env python3
"""Tiny first-boot web form (shareable image). Writes /boot/firmware/station.conf.

Bind: 0.0.0.0:9091 — stop after successful apply. Not used by a personal station package.
"""
from __future__ import annotations

import html
import subprocess
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
from urllib.parse import parse_qs

BOOT_PATHS = [
    Path("/boot/firmware/station.conf"),
    Path("/boot/station.conf"),
]
MARKER = Path("/var/lib/shareable-station/firstboot-done")
EXAMPLE = Path(__file__).resolve().parents[1] / "config" / "station.conf.example"

FORM_KEYS = [
    "LINUX_USER",
    "LINUX_PASSWORD",
    "HOSTNAME",
    "SYSOP_CALL",
    "BBS_CALL",
    "BBS_ALIAS",
    "NODE_CALL",
    "NODE_ALIAS",
    "LOCATOR",
    "H_ROUTE",
    "BPQ_WEB_USER",
    "BPQ_WEB_PASSWORD",
    "WIFI_SSID",
    "WIFI_PSK",
    "WIFI_SSID_2",
    "WIFI_PSK_2",
    "WIFI_COUNTRY",
    "HOTSPOT_NET",
    "HOME_NET",
]


def boot_target() -> Path:
    for p in BOOT_PATHS:
        if p.parent.is_dir():
            return p
    return BOOT_PATHS[0]


class Handler(BaseHTTPRequestHandler):
    def log_message(self, fmt: str, *args) -> None:  # quieter
        sys.stderr.write("%s - %s\n" % (self.address_string(), fmt % args))

    def do_GET(self) -> None:
        if MARKER.exists():
            self._page(200, "<p>Station already configured. You can close this page.</p>")
            return
        fields = "\n".join(
            f'<label>{html.escape(k)}<br><input name="{html.escape(k)}" '
            f'style="width:100%;max-width:28rem"></label><br><br>'
            for k in FORM_KEYS
        )
        body = f"""<!doctype html><html><head><meta charset=utf-8>
<title>Station setup</title></head><body style="font-family:sans-serif;max-width:40rem;margin:2rem">
<h1>Packet station setup</h1>
<p>Fill your callsign, passwords, grid, and Wi‑Fi. Then click Save.
The Pi will apply settings and restart packet services.</p>
<form method="POST">{fields}
<button type="submit">Save and apply</button>
</form>
<p style="color:#555;font-size:0.9rem">Or edit <code>station.conf</code> on the
boot partition of the SD card (see station.conf.example).</p>
</body></html>"""
        self._page(200, body)

    def do_POST(self) -> None:
        length = int(self.headers.get("Content-Length", "0"))
        raw = self.rfile.read(length).decode("utf-8", errors="replace")
        qs = parse_qs(raw, keep_blank_values=True)
        lines = ["# Written by station-config-web.py", ""]
        for k in FORM_KEYS:
            v = (qs.get(k) or [""])[0].strip()
            lines.append(f"{k}={v}")
        target = boot_target()
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text("\n".join(lines) + "\n", encoding="utf-8")
        try:
            subprocess.run(
                ["systemctl", "start", "station-firstboot.service"],
                check=False,
                timeout=120,
            )
        except Exception as exc:  # noqa: BLE001
            self._page(500, f"<p>Wrote {html.escape(str(target))} but apply failed: {html.escape(str(exc))}</p>")
            return
        self._page(
            200,
            f"<p>Saved <code>{html.escape(str(target))}</code> and started apply. "
            "Wait about a minute, then open port <b>8080</b> / <b>9090</b>.</p>",
        )

    def _page(self, code: int, body: str) -> None:
        data = body.encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


def main() -> int:
    if MARKER.exists():
        print("firstboot already done — web configurator exiting")
        return 0
    host, port = "0.0.0.0", 9091
    print(f"station-config-web on http://{host}:{port}/ (example at {EXAMPLE})")
    HTTPServer((host, port), Handler).serve_forever()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
