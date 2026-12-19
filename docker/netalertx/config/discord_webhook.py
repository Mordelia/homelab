"""Runs the stock NetAlertX webhook publisher, only changing the sender name shown in Discord.
If the plugin changes one day, it simply runs unmodified: the alert is never lost."""
import sys
P = "/app/server/plugins/_publisher_webhook/webhook.py"
src = open(P).read().replace('_json_payload = {"text": payloadData}',
                             '_json_payload = {"username": "Homelab Réseau", "text": payloadData}')
sys.argv[0] = P
sys.path.insert(0, P.rsplit("/", 1)[0])
exec(compile(src, P, "exec"), {"__name__": "__main__", "__file__": P})
