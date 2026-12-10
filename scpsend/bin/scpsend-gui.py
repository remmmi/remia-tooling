#!/usr/bin/env python3
# scpsend-gui.py -- Envoie des fichiers/dossiers dans /tmp/ d'un hote SSH, dans une petite fenetre.
# Usage : scpsend-gui.py <host> <chemin>...
# Tkinter seul : aucune dependance a un bureau (ni GTK, ni Qt). Pas de terminal, donc pas de
# saisie de mot de passe : scp tourne en BatchMode, l'hote doit accepter la cle.
# Reussite : la fenetre se ferme seule. Echec : le message de scp reste affiche.
import os
import subprocess
import sys
import tkinter as tk
from tkinter import ttk

FERMETURE_MS = 1500


def commande(host, chemins):
    return ["scp", "-r", "-o", "BatchMode=yes", "--"] + list(chemins) + [host + ":/tmp/"]


def resume(chemins):
    if len(chemins) == 1:
        return os.path.basename(chemins[0].rstrip("/")) or chemins[0]
    return "%d elements" % len(chemins)


def main(argv):
    if len(argv) < 3:
        print("Usage: scpsend-gui.py <host> <chemin>...", file=sys.stderr)
        return 2
    host, chemins = argv[1], argv[2:]
    code = [1]

    root = tk.Tk()
    root.title("scpsend")
    root.resizable(False, False)
    cadre = ttk.Frame(root, padding=12)
    cadre.pack()
    ttk.Label(cadre, text="%s  ->  %s:/tmp/" % (resume(chemins), host)).pack(anchor="w")
    barre = ttk.Progressbar(cadre, mode="indeterminate", length=320)
    barre.pack(pady=8)
    barre.start(12)
    etat = ttk.Label(cadre, text="envoi...", wraplength=320, justify="left")
    etat.pack(anchor="w")

    proc = subprocess.Popen(commande(host, chemins), stdin=subprocess.DEVNULL,
                            stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True)

    def fermer():
        if proc.poll() is None:
            proc.terminate()
        root.destroy()

    def suivre():
        if proc.poll() is None:
            root.after(100, suivre)
            return
        code[0] = proc.returncode
        barre.stop()
        barre.configure(mode="determinate", value=100 if code[0] == 0 else 0)
        if code[0] == 0:
            etat.configure(text="[OK] envoye")
            root.after(FERMETURE_MS, root.destroy)
        else:
            erreur = (proc.stderr.read() or "").strip().splitlines()[-4:]
            etat.configure(text="[FAIL] code %d\n%s" % (code[0], "\n".join(erreur)))
            ttk.Button(cadre, text="Fermer", command=root.destroy).pack(anchor="e", pady=(8, 0))

    root.protocol("WM_DELETE_WINDOW", fermer)
    root.after(100, suivre)
    root.mainloop()
    return code[0]


if __name__ == "__main__":
    sys.exit(main(sys.argv))
