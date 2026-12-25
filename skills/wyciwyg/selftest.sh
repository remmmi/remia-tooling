#!/usr/bin/env bash
# Autotest de wyciwyg : serveur, écoute, signal, file des tâches et pause, dans un dossier et sur un port jetables.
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

        # File des tâches : une par commentaire, noire tant que l'agent n'y a pas touché.
        def geste(*mots):
            return subprocess.run(outil + list(mots) + dossier, capture_output=True, text=True, timeout=10)
        def vue():
            return json.loads(appel("/retours")[1])
        journal.write_text(""); pathlib.Path(tmp, "retours", "lu").unlink()
        n1 = json.loads(appel("/retours", {"commentaire": "Le bouton du panier est trop petit sur téléphone"})[1])["id"]
        n2 = json.loads(appel("/retours", {"commentaire": "Titre"})[1])["id"]
        vu("chaque commentaire reçoit un numéro, rendu à la bulle et à l'agent", n2 == n1 + 1 and [l["id"] for l in attendre()] == [n1, n2])
        vu("tâche en file, titre provisoire de cinq mots", vue()["taches"] == [{"id": n1, "etat": "file", "titre": "Le bouton du panier est"}, {"id": n2, "etat": "file", "titre": "Titre"}])
        vu("titre de six mots refusé", geste("tache", str(n1), "cours", "un deux trois quatre cinq six").returncode == 1)
        vu("tâche inconnue refusée", geste("tache", "999", "cours").returncode == 1)
        geste("tache", str(n1), "cours", "Bouton panier agrandi")
        vu("l'agent prend la tâche et la nomme", vue()["taches"][0] == {"id": n1, "etat": "cours", "titre": "Bouton panier agrandi"})
        vu("décision refusée hors attente d'approbation", appel("/retours", {"decision": "approuve", "tache": n1})[0] == 409)
        vu("décision inconnue refusée", appel("/retours", {"decision": "peut-être", "tache": n1})[0] == appel("/retours", {"decision": "refuse", "tache": "x"})[0] == 400)
        geste("tache", str(n1), "attente")
        vu("sans titre, celui d'avant reste", vue()["taches"][0] == {"id": n1, "etat": "attente", "titre": "Bouton panier agrandi"})
        appel("/retours", {"decision": "refuse", "tache": n1, "commentaire": " encore trop petit "})
        lus = attendre()
        vu("refus : la tâche revient à l'agent, avec la raison", vue()["taches"][0]["etat"] == "cours" and len(lus) == 1 and "id" not in lus[0]
           and (lus[0]["decision"], lus[0]["tache"], lus[0]["titre"], lus[0]["commentaire"]) == ("refuse", n1, "Bouton panier agrandi", "encore trop petit"))
        # Avis : sur une tâche de la liste, à tout moment, avec la page et l'élément visé.
        vu("avis vide refusé", appel("/retours", {"decision": "avis", "tache": n1, "commentaire": " "})[0] == 422)
        code = appel("/retours", {"decision": "avis", "tache": n1, "commentaire": "la fiche est cassée", "page": "/fiche", "element": "ul.cimaise", "texte": "Accroché", "fenetre": "1918x893"})[0]
        lus = attendre()
        vu("avis sur une tâche en cours : l'agent le reçoit avec la page et l'élément, l'état ne change pas", code == 200 and vue()["taches"][0]["etat"] == "cours" and len(lus) == 1
           and "id" not in lus[0] and (lus[0]["decision"], lus[0]["tache"], lus[0]["commentaire"], lus[0]["page"], lus[0]["element"], lus[0]["fenetre"]) == ("avis", n1, "la fiche est cassée", "/fiche", "ul.cimaise", "1918x893"))
        geste("tache", str(n1), "attente")
        vu("approbation : verte, et l'agent en est prévenu", appel("/retours", {"decision": "approuve", "tache": n1})[0] == 200
           and vue()["taches"][0]["etat"] == "approuve" and attendre()[0]["decision"] == "approuve")
        vu("avis sur une tâche approuvée : elle revient à l'agent", appel("/retours", {"decision": "avis", "tache": n1, "commentaire": "finalement non"})[0] == 200
           and vue()["taches"][0]["etat"] == "cours" and attendre()[0]["decision"] == "avis")
        geste("tache", str(n1), "approuve")

        # Pause : plus de nouveau commentaire, les décisions passent encore.
        geste("tache", str(n2), "attente"); geste("fermer", "refonte du panier")
        code, corps, _ = appel("/retours", {"commentaire": "un de plus"})
        vu("bulle en pause : commentaire refusé, raison dite", code == 423 and "refonte du panier" in json.loads(corps)["erreur"] and vue()["ferme"] == "refonte du panier")
        vu("en pause, une décision passe", appel("/retours", {"decision": "approuve", "tache": n2})[0] == 200)
        geste("ouvrir")
        n3 = json.loads(appel("/retours", {"commentaire": "après la pause"})[1])["id"]
        vu("bulle rouverte", vue()["ferme"] is None and n3 == n2 + 1)
        liste = geste("taches").stdout
        vu("taches : la liste de l'agent", liste.startswith("Bulle ouverte") and "approuve" in liste and "après la pause" in liste
           and json.loads(geste("taches", "--json").stdout) == {"ferme": None, "taches": vue()["taches"]})
        for n in range(3):
            n = json.loads(appel("/retours", {"commentaire": f"lot {n}"})[1])["id"]; geste("tache", str(n), "approuve")
        vu("seules les trois dernières tâches approuvées restent affichées", [t["id"] for t in vue()["taches"] if t["etat"] == "approuve"] == [n - 2, n - 1, n]
           and n1 not in [t["id"] for t in vue()["taches"]])
        journal.write_text("")
        vu("journal vidé : une tâche neuve n'hérite pas d'un vieil état", (json.loads(appel("/retours", {"commentaire": "neuf"})[1])["id"], vue()["taches"]) == (n + 1, [{"id": n + 1, "etat": "file", "titre": "neuf"}]))
    finally:
        serveur.terminate(); serveur.wait()

print("TOUT VERT" if not ko else f"{ko} contrôle(s) en échec")
sys.exit(ko > 0)
PY
