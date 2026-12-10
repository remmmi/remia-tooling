#!/usr/bin/env python3
# scpsend-nemo-tree.py -- Range les actions Nemo de scpsend dans le sous-menu "Envoyer SCP".
# Usage : scpsend-nemo-tree.py <actions-tree.json> [hote...]
# Sans hote : le sous-menu est retire.
# Seul le noeud "scpsend-submenu" est reecrit ; le reste de l'arbre (les rangements faits par
# l'utilisateur dans l'editeur de Nemo) est garde tel quel. Un arbre illisible n'est pas touche.
import json
import os
import sys

UUID = "scpsend-submenu"


def main(argv):
    if len(argv) < 2:
        print("Usage: scpsend-nemo-tree.py <actions-tree.json> [hote...]", file=sys.stderr)
        return 2
    path, hosts = argv[1], argv[2:]
    try:
        with open(path, encoding="utf-8") as f:
            tree = json.load(f)
        top = tree["toplevel"]
        if not isinstance(top, list):
            return 0
    except FileNotFoundError:
        if not hosts:
            return 0
        tree = {"toplevel": []}
        top = tree["toplevel"]
    except (ValueError, KeyError, TypeError):
        return 0

    node = next((n for n in top if isinstance(n, dict) and n.get("uuid") == UUID), None)
    if not hosts:
        if node is None:
            return 0
        top.remove(node)
    else:
        if node is None:
            node = {"type": "submenu", "uuid": UUID,
                    "user-label": "Envoyer SCP", "user-icon": "network-server"}
            top.append(node)
        node["children"] = [
            {"type": "action", "uuid": "scpsend-%s.nemo_action" % h, "user-label": h}
            for h in hosts]

    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    tmp = path + ".scpsend"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(tree, f, indent=2, ensure_ascii=False)
        f.write("\n")
    os.replace(tmp, path)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
