#!/usr/bin/env python3
"""Geliştirme aracı: Supabase'i taklit eden küçük HTTP sunucusu.

Gerçek Supabase gerektirmeden, backend/schema.sql'i YEREL bir PostgreSQL'de
çalıştırıp Godot istemcisini uçtan uca denemek içindir. Üretimde kullanılmaz.

  python3 mock_server.py --port 8765 --db emutest [--sudo-user postgres]

/auth/v1/signup       -> sahte anonim oturum (jeton = "mock.<uuid>")
/auth/v1/token        -> oturum yenileme
/rest/v1/rpc/<fn>     -> fonksiyonu 'authenticated' rolüyle, jeton sahibi adına çağırır
"""
import argparse, json, subprocess, uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

SETOF = {"leaderboard"}
ROW = {"upsert_player"}
VOID = {"leave_clan", "leave_room"}
ARRAYS = {"p_games"}
ALLOWED = {"upsert_player", "leaderboard", "weekly_leaderboard", "create_clan", "join_clan", "my_clan", "leave_clan",
           "create_room", "join_room", "quick_match", "room_state", "leave_room",
           "start_room", "submit_result", "report_player", "delete_my_data"}


def lit(k, v):
    if k in ARRAYS:
        return "ARRAY[" + ",".join(lit("", x) for x in v) + "]::text[]"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(v)
    if v is None:
        return "null"
    return "$q$" + str(v).replace("$q$", "") + "$q$"


class H(BaseHTTPRequestHandler):
    db = "emutest"
    sudo = None

    def log_message(self, *a):
        pass

    def _send(self, code, obj):
        b = json.dumps(obj).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(b)))
        self.end_headers()
        self.wfile.write(b)

    def _body(self):
        n = int(self.headers.get("Content-Length") or 0)
        raw = self.rfile.read(n) if n else b""
        return json.loads(raw) if raw else {}

    def _session(self, uid):
        return {"access_token": "mock." + uid, "refresh_token": "ref." + uid,
                "expires_in": 3600, "user": {"id": uid}}

    def do_POST(self):
        body = self._body()
        if self.path.startswith("/auth/v1/signup"):
            uid = str(uuid.uuid4())
            self._psql(f"insert into auth.users values ('{uid}')", None)
            return self._send(200, self._session(uid))
        if self.path.startswith("/auth/v1/token"):
            ref = body.get("refresh_token", "")
            if not ref.startswith("ref."):
                return self._send(400, {"message": "geçersiz yenileme jetonu"})
            return self._send(200, self._session(ref[4:]))
        if self.path.startswith("/rest/v1/rpc/"):
            fn = self.path.split("/rpc/")[1].split("?")[0]
            tok = (self.headers.get("Authorization") or "").replace("Bearer ", "")
            if fn not in ALLOWED:
                return self._send(404, {"message": "fonksiyon yok"})
            if not tok.startswith("mock."):
                return self._send(401, {"message": "oturum yok"})
            uid = tok[5:]
            args = ", ".join(f"{k} => {lit(k, v)}" for k, v in body.items())
            call = f"public.{fn}({args})"
            if fn in SETOF:
                q = f"select coalesce(jsonb_agg(t), '[]'::jsonb) from {call} t"
            elif fn in ROW:
                q = f"select to_jsonb(t) from {call} t"
            elif fn in VOID:
                q = f"select (select null from {call})::text, 'null'"
                q = f"select count(*) from (select {call}) x"
            else:
                q = f"select {call}"
            ok, out = self._psql(q, uid)
            if not ok:
                return self._send(400, {"message": out})
            if fn in VOID:
                return self._send(200, None)
            return self._send(200, json.loads(out) if out else None)
        self._send(404, {"message": "yok"})

    def _psql(self, sql, uid):
        script = "set role authenticated;\n" if uid else ""
        if uid:
            script += f"select set_config('request.jwt.claim.sub','{uid}',false) as _s \\gset\n"
        script += "\\pset tuples_only on\n\\pset format unaligned\n" + sql + ";\n"
        cmd = ["psql", "-X", "-q", "-v", "ON_ERROR_STOP=1", self.db, "-f", "-"]
        if self.sudo:
            cmd = ["su", self.sudo, "-c", " ".join("'" + c.replace("'", "'\\''") + "'" for c in cmd)]
        p = subprocess.run(cmd, input=script, capture_output=True, text=True)
        if p.returncode != 0:
            msg = p.stderr.strip().split("\n")[0].replace("ERROR:  ", "")
            return False, msg
        return True, p.stdout.strip()


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, default=8765)
    ap.add_argument("--db", default="emutest")
    ap.add_argument("--sudo-user", default=None)
    a = ap.parse_args()
    H.db, H.sudo = a.db, a.sudo_user
    print("mock sunucu http://127.0.0.1:%d" % a.port, flush=True)
    ThreadingHTTPServer(("127.0.0.1", a.port), H).serve_forever()
