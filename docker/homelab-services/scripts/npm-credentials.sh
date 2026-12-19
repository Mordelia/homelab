#!/usr/bin/env python3
"""Create a limited NPM account for homelab-services (run once, on the NAS).

Asks for your NPM login, uses it only to create the account, and never stores it.
"""
import getpass, json, os, secrets, sys, urllib.error, urllib.request

URL = os.environ.get("NPM_URL", "http://127.0.0.1:81")
OUT = os.path.expanduser(os.environ.get("NPM_OUT", "~/.config/homelab-npm.json"))
MAIL = "homelab-services@homelab.lan"


def api(method, path, data=None, token=None):
    h = {"Content-Type": "application/json", **({"Authorization": "Bearer " + token} if token else {})}
    req = urllib.request.Request(URL + "/api" + path, json.dumps(data).encode() if data is not None else None, h, method=method)
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            return json.loads(r.read() or "null")
    except urllib.error.HTTPError as e:
        sys.exit(f"❌ {path} : {e.code} {json.loads(e.read() or '{}').get('error', {}).get('message', '')}")


mail = input("E-mail de ton compte Nginx Proxy Manager : ").strip()
t = api("POST", "/tokens", {"identity": mail, "secret": getpass.getpass("Mot de passe (rien ne s'affiche) : ")})
if "token" not in t:
    t = api("POST", "/tokens/2fa", {"challenge_token": t["challenge_token"], "code": input("Code à 6 chiffres : ").strip()})
admin = t["token"]
pw = secrets.token_urlsafe(24)
old = next((u for u in api("GET", "/users", token=admin) if u["email"] == MAIL), None)
if old:
    uid = old["id"]
    api("PUT", f"/users/{uid}/auth", {"type": "password", "secret": pw}, admin)
else:
    uid = api("POST", "/users", {"name": "homelab-services", "nickname": "homelab", "email": MAIL, "roles": [],
                                 "is_disabled": False, "auth": {"type": "password", "secret": pw}}, admin)["id"]
api("PUT", f"/users/{uid}/permissions", {"visibility": "all", "proxy_hosts": "manage", "access_lists": "view",
    "redirection_hosts": "hidden", "dead_hosts": "hidden", "streams": "hidden", "certificates": "hidden"}, admin)
api("POST", "/tokens", {"identity": MAIL, "secret": pw})
with open(os.open(OUT, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as f:
    json.dump({"email": MAIL, "password": pw}, f)
print("✅ Compte homelab-services prêt. Ton mot de passe n'a pas été enregistré.")
