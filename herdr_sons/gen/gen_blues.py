#!/usr/bin/env python3
# gen_blues.py - fabrique la bibliotheque de sons herdr de blues : des
# accords et des petites phrases joues par des clochettes synthetiques.
#
#   python3 gen_blues.py            ecrit ../sons/blues/NN-nom.mp3
#
# Demande numpy et ffmpeg (avec libmp3lame). Les mp3 produits sont commites :
# une machine qui installe le plugin n'a besoin ni de l'un ni de l'autre.
#
# Une recette = (nom, tonique, notes). La tonique est en demi-tons au-dessus
# du la 440 ; chaque note = (intervalle depuis la tonique, instant en s,
# volume relatif). Ajouter une ligne a la fin de RECETTES puis relancer.
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

SR = 44100
DUREE = 1.5           # secondes de synthese, l'echo ajoute ~0,25 s
CRETE_DB = -11.0      # niveau de sortie : present sans saturer
DECAY = 3.6
# timbre de clochette : (rapport de frequence, amplitude, vitesse d'extinction)
PARTIELS = ((1.0, 1.0, 1.0), (2.76, 0.22, 2.2), (5.40, 0.06, 3.5))

MI, SOL, LA, DO, RE = 7, 10, 12, 3, 5


def egrene(intervalles, pas=0.065, vol=0.18):
    return [(iv, i * pas, vol * (1 - 0.05 * i)) for i, iv in enumerate(intervalles)]


RECETTES = [
    ("mi-7-diese9", MI, egrene([0, 4, 10, 15])),
    ("la-9", LA - 12, egrene([0, 4, 10, 14])),
    ("sol-13", SOL - 12, egrene([0, 10, 16, 21], pas=0.08)),
    # appoggiature : la tierce mineure glisse vers la majeure
    ("do-tierce-bleue", DO, [(3, 0.00, 0.10), (4, 0.07, 0.19), (7, 0.17, 0.17), (10, 0.27, 0.16)]),
    ("re-6", RE, egrene([0, 4, 7, 9, 12], pas=0.055)),
    ("mi-mineur-7", MI, egrene([0, 3, 7, 10], pas=0.08)),
    ("la-7-descendant", LA - 12, egrene([12, 10, 7, 4], pas=0.09)),
    ("sol-pentatonique", SOL - 12, egrene([0, 3, 5, 7, 10], pas=0.10, vol=0.17)),
    # phrase descendante avec la quinte diminuee en passage
    ("do-note-bleue", DO, [(7, 0.00, 0.18), (6, 0.10, 0.09), (5, 0.19, 0.16), (3, 0.30, 0.15), (0, 0.42, 0.19)]),
    ("re-9-sus4", RE, egrene([0, 5, 10, 14], pas=0.07)),
    ("mi-9-sans-tonique", MI - 12, egrene([4, 10, 14, 19], pas=0.07)),
    ("la-turnaround", LA - 12, [(10, 0.00, 0.17), (9, 0.12, 0.15), (8, 0.24, 0.13), (7, 0.36, 0.18), (12, 0.36, 0.14)]),
]


def synthese(tonique, notes):
    n = int(SR * DUREE)
    buf = np.zeros(n)
    for intervalle, t0, amp in notes:
        freq = 440.0 * 2 ** ((tonique + intervalle) / 12)
        i0 = int(t0 * SR)
        t = np.arange(n - i0) / SR
        attaque = np.minimum(1.0, t / 0.004)
        s = sum(a * np.exp(-t * DECAY * d) * np.sin(2 * np.pi * freq * r * t)
                for r, a, d in PARTIELS)
        buf[i0:] += amp * attaque * s
    fondu = int(0.35 * SR)
    buf[-fondu:] *= np.linspace(1.0, 0.0, fondu)
    return buf / np.max(np.abs(buf)) * 0.5


def crete_db(chemin, filtre):
    err = subprocess.run(["ffmpeg", "-hide_banner", "-i", chemin, "-af",
                          filtre + ",volumedetect", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    for ligne in err.splitlines():
        if "max_volume:" in ligne:
            return float(ligne.split("max_volume:")[1].split()[0])
    raise SystemExit("volumedetect muet pour " + chemin)


def main():
    ici = os.path.dirname(os.path.abspath(__file__))
    sortie = os.path.normpath(os.path.join(ici, "..", "sons", "blues"))
    os.makedirs(sortie, exist_ok=True)
    filtre = "aecho=0.8:0.5:110|230:0.22|0.10,highpass=f=300"
    with tempfile.TemporaryDirectory() as tmp:
        for i, (nom, tonique, notes) in enumerate(RECETTES, 1):
            wav = os.path.join(tmp, "s.wav")
            pcm = (synthese(tonique, notes) * 32767).astype("<i2")
            with wave.open(wav, "w") as w:
                w.setnchannels(1)
                w.setsampwidth(2)
                w.setframerate(SR)
                w.writeframes(pcm.tobytes())
            gain = CRETE_DB - crete_db(wav, filtre)
            mp3 = os.path.join(sortie, "%02d-%s.mp3" % (i, nom))
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-af",
                            "%s,volume=%.1fdB" % (filtre, gain), "-ac", "2",
                            "-c:a", "libmp3lame", "-q:a", "3", mp3], check=True)
            print(mp3)


if __name__ == "__main__":
    sys.exit(main())
