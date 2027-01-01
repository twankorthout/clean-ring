"""Nagebootste Home Assistant voor de test: https://ha.test, met dezelfde soort antwoorden als de echte."""
import http.server, json, os, ssl, time

STATE = ["on", "on 12", "18.4", "18.5", "17", "15", "19", "1"]


def entity(name, state, **attributes):
    now = "2026-12-27T12:00:00.000000+00:00"
    return {"entity_id": name, "state": state, "attributes": attributes, "last_changed": now, "last_reported": now, "last_updated": now,
            "context": {"id": "00000000000000000000000000", "parent_id": None, "user_id": "00000000000000000000000000000000"}}


def house():
    lamp = dict(supported_color_modes=["color_temp", "xy"], color_mode=None, brightness=None, min_color_temp_kelvin=2000, max_color_temp_kelvin=6535,
                hs_color=None, rgb_color=None, xy_color=None, friendly_name="Lamp", supported_features=40)
    climate = dict(hvac_modes=["off", "auto", "heat"], min_temp=0.0, max_temp=35.0, target_temp_step=0.1, current_temperature=18.5, temperature=17.0,
                   preset_modes=["home", "asleep", "away", "vacation", "no_frost"], hvac_action="idle", preset_mode="home", friendly_name="Climate", supported_features=401)
    script = dict(last_triggered="2026-12-27T06:00:00.000000+00:00", mode="single", current=0, icon="mdi:bed", friendly_name="Script")
    out = [entity("script.horloge", "on", **script), entity("script.example", "on", **script), entity("media_player.tv", "off", app_id="x", device_class="tv", friendly_name="TV")]
    out += [entity(f"light.lamp_{i}", "off", **lamp) for i in range(4)] + [entity("climate.room", "heat", **climate)] * 3
    return out + [entity("script.example", "off", **script), entity("script.horloge", "off", **script)]


class Handler(http.server.BaseHTTPRequestHandler):
    def answer(self, code, data, kind="application/json"):
        body = data if isinstance(data, bytes) else json.dumps(data, separators=(",", ":")).encode()
        self.send_response(code)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
        print("   ->", code, len(body), "bytes", flush=True)

    def handle_any(self):
        body = self.rfile.read(int(self.headers.get("Content-Length") or 0)).decode()
        mode = open("/tmp/mode").read().strip()
        if os.path.exists("/tmp/tv"):  # de test zet de tv zelf in een stand
            STATE[1] = open("/tmp/tv").read().strip()
            os.remove("/tmp/tv")
        print(time.strftime("%H:%M:%S"), f"{time.time() % 1:.2f}"[1:], f"{self.command} {self.path} | {self.headers.get('Authorization')} | {self.headers.get('Content-Type')} | {body} [{mode}]", flush=True)
        if mode == "hang":
            time.sleep(60)
        if mode == "html":
            return self.answer(200, b"<html>router</html>", "text/html")
        if mode == "401" or self.headers.get("Authorization") != "Bearer TEST.token_1":
            return self.answer(401, b"401: Unauthorized", "text/plain; charset=utf-8")
        if mode == "404html":
            return self.answer(404, b"<html>404</html>", "text/html")
        if mode in ("500", "502"):
            return self.answer(int(mode), b"500 Internal Server Error", "text/plain; charset=utf-8")
        if self.command == "GET" and self.path == "/api/states/sensor.horloge":
            if mode == "404":
                return self.answer(404, {"message": "Entity not found."})
            time.sleep(float(open("/tmp/traagkijk").read() or 0.8) if os.path.exists("/tmp/traagkijk") else 0.8)
            return self.answer(200, entity("sensor.horloge", "|".join(STATE), friendly_name="Horloge", icon="mdi:watch"))
        if self.command == "POST" and self.path == "/api/services/script/horloge" and mode != "400":
            data = json.loads(body)
            button = data["button"]
            if button == "lights":
                STATE[0] = "off" if STATE[0] == "on" else "on"
            elif button == "tv":
                for key in data["keys"].split(","):
                    name, _, count = key.partition("*")
                    volume = int(STATE[1].split(" ")[1]) if " " in STATE[1] else 12
                    if name in ("louder", "softer") and STATE[1] != "off":
                        STATE[1] = f"on {volume + int(count or 1) * (1 if name == 'louder' else -1)}"
                    elif name == "off" or (name == "power" and STATE[1] != "off"):
                        STATE[1] = "off"
                    elif name in ("on", "power", "youtube", "vod") and STATE[1] == "off":
                        STATE[1] = "on 12"
                time.sleep(float(open("/tmp/traag").read() or 0.6))
                return self.answer(200, [entity("script.horloge", "off", mode="parallel", current=0, friendly_name="Horloge")])
            elif button == "heating":
                STATE[3] = str(data["temperature"])
            elif button in ("sleep", "leaving"):
                STATE[0], STATE[1], STATE[3] = "off", "off", STATE[4 if button == "sleep" else 5]
            elif button == "home":
                STATE[0], STATE[3] = "on", STATE[6]
            time.sleep(1.5)
            return self.answer(200, house())
        self.answer(400, b"400: Bad Request", "text/plain; charset=utf-8")

    do_GET = do_POST = handle_any

    def log_message(self, *args):
        pass


server = http.server.ThreadingHTTPServer(("127.0.0.1", 443), Handler)
context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
context.load_cert_chain("/tmp/ha.crt", "/tmp/ha.key")
server.socket = context.wrap_socket(server.socket, server_side=True)
server.serve_forever()
