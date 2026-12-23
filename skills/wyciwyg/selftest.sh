#!/usr/bin/env bash
# Autotest de wyciwyg : serveur, écoute et signal, dans un dossier et sur un port jetables.
#   ./selftest.sh      code retour 0 = tout vert
set -uo pipefail
DIR="$(CDPATH= cd -- "$(dirname "$0")" && pwd)"
exec python3 - "$DIR" <<'PY'
import json, pathlib, re, subprocess, sys, tempfile, urllib.error, urllib.request

racine = pathlib.Path(sys.argv[1])
outil = [sys.executable, str(racine / "bin" / "wyciwyg")]
SITE = "http://localhost:3000"
ko = 0
def vu(nom, bon):
    global ko
    print("OK " if bon else "KO ", nom)
    ko += not bon

with tempfile.TemporaryDirectory() as tmp:
    dossier = ["--dossier", f"{tmp}/retours"]
    absent = subprocess.run(outil + ["attendre"] + dossier, capture_output=True, text=True, timeout=10)
    vu("attendre sans serveur : refus clair, pas d'attente sans fin", absent.returncode == 1 and "Dossier absent" in absent.stderr)
    serveur = subprocess.Popen(outil + ["servir", "--port", "0", "--origine", SITE] + dossier, stdout=subprocess.PIPE, text=True)
    try:
        serveur.stdout.readline()
        base = re.search(r"http://localhost:\d+", serveur.stdout.readline())[0].replace("localhost", "127.0.0.1")
        def appel(chemin, corps=None, origine=SITE):
            r = urllib.request.Request(base + chemin, data=None if corps is None else corps if isinstance(corps, bytes) else json.dumps(corps).encode())
            if origine: r.add_header("Origin", origine)
            try:
                with urllib.request.urlopen(r, timeout=5) as rep: return rep.status, rep.read(), rep.headers
            except urllib.error.HTTPError as e: return e.code, e.read(), e.headers
        def attendre():
            r = subprocess.run(outil + ["attendre"] + dossier, capture_output=True, timeout=10)
            return [json.loads(l) for l in r.stdout.decode().splitlines()]

        code, js, _ = appel("/_wyciwyg/bulle.js")
        vu("bulle servie, préfixe de relais accepté", code == 200 and b"attachShadow" in js)
        code, _, h = appel("/retours", {"commentaire": " Bouton\nà droite é ", "page": "/a", "texte": "x" * 900, "fenetre": 5, "autre": "non"})
        vu("commentaire accepté pour l'origine nommée", code == 200 and h["Access-Control-Allow-Origin"] == SITE)
        vu("autre origine refusée", appel("/retours", {"commentaire": "intrus"}, "http://ailleurs.example")[0] == 403)
        vu("origine absente refusée", appel("/retours", {"commentaire": "intrus"}, None)[0] == 403)
        vu("commentaire vide refusé", appel("/retours", {"commentaire": "  "})[0] == 422)
        vu("JSON invalide ou d'un autre type refusé", appel("/retours", b"{")[0] == appel("/retours", [])[0] == 400)
        vu("corps trop gros refusé", appel("/retours", b"x" * 70000)[0] == 413)
        lus = attendre()
        vu("attendre rend le seul commentaire valable, champs coupés", len(lus) == 1 and lus[0]["commentaire"] == "Bouton\nà droite é"
           and len(lus[0]["texte"]) == 200 and lus[0]["fenetre"] == "" and "autre" not in lus[0])
        appel("/retours", {"commentaire": "deux"}); appel("/retours", {"commentaire": "trois \ud800"})
        vu("attendre reprend où il s'était arrêté", [l["commentaire"] for l in attendre()] == ["deux", "trois ?"])
        journal = pathlib.Path(tmp, "retours", "retours.jsonl"); journal.write_text("")
        appel("/retours", {"commentaire": "quatre"})
        vu("journal vidé : l'écoute repart du début", [l["commentaire"] for l in attendre()] == ["quatre"])
        avant = json.loads(appel("/retours")[1])["signal"]
        subprocess.run(outil + ["recharger"] + dossier, check=True)
        vu("recharger fait monter le signal", avant == 0 < json.loads(appel("/retours")[1])["signal"])
    finally:
        serveur.terminate(); serveur.wait()

print("TOUT VERT" if not ko else f"{ko} contrôle(s) en échec")
sys.exit(ko > 0)
PY
