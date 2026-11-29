#!/usr/bin/env python3
# gen_noel.py - fabrique la bibliotheque de sons herdr de Noel : debuts de
# chants traditionnels (domaine public) joues par des clochettes
# synthetiques, certains avec des grelots de traineau.
#
#   python3 gen_noel.py             ecrit ../sons/noel/NN-nom.mp3
#   python3 gen_noel.py 03 07       ne refait que ces numeros
#
# Demande numpy et ffmpeg (avec libmp3lame). Les mp3 produits sont commites :
# une machine qui installe le plugin n'a besoin ni de l'un ni de l'autre.
#
# Une recette = (numero, nom, tonique, notes, grelots). Le numero nomme le
# fichier et sert de graine aux grelots : il ne change jamais, un son retire
# laisse un trou. La tonique est en demi-tons au-dessus du la 440 ; chaque
# note = (intervalle depuis la tonique, instant en s, volume relatif).
# grelots = volume des grelots (0 = aucun).
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

SR = 44100
DUREE = 2.8           # secondes de synthese, l'echo ajoute ~0,25 s
TEMPO = 1.4           # etire les instants des recettes : > 1 = moins presse
CRETE_DB = -11.0      # consigne ; le mp3 sort a environ -14 dB de crete
DECAY = 2.4           # extinction lente : la clochette tinte longtemps
PARTIELS = ((1.0, 1.0, 1.0), (2.76, 0.32, 1.8), (5.40, 0.10, 3.0))

DO6, RE6, SOL5, LA5, FA5, SIB5 = 15, 17, 10, 12, 8, 13


def phrase(intervalles, instants, vol=0.17):
    return [(iv, t, vol) for iv, t in zip(intervalles, instants)]


def pas(n, d, t0=0.0):
    return [t0 + i * d for i in range(n)]


RECETTES = [
    (1, "vive-le-vent", DO6, phrase([4, 4, 4, 4, 4, 4], [0, .17, .34, .68, .85, 1.02]), 0.5),
    (2, "vive-le-vent-refrain", DO6, phrase([4, 7, 0, 2, 4], [0, .18, .36, .63, .72]), 0.4),
    (3, "douce-nuit", SIB5, phrase([7, 9, 7, 4], [0, .42, .56, .84], vol=0.15), 0),
    (4, "mon-beau-sapin", SOL5 + 12, phrase([-5, 0, 0, 0, 2, 4], [0, .18, .45, .54, .80, .98]), 0),
    (5, "joy-to-the-world", RE6, phrase([12, 11, 9, 7, 5, 4, 2, 0], [0, .16, .28, .32, .56, .64, .80, .96], vol=0.15), 0),  # noire, croche pointee, double, noire pointee, croche, noire, noire
    (6, "carol-of-the-bells", LA5 + 5, phrase([3, 2, 3, 0, 3, 2, 3, 0], [0, .16, .24, .32, .48, .64, .72, .80], vol=0.14), 0),
    # suites de Carol of the Bells : le motif a la tierce, avec la basse qui
    # descend, puis le motif final et sa cloche grave
    (7, "carol-tierce", LA5 + 5, phrase([7, 5, 7, 3, 7, 5, 7, 3], [0, .16, .24, .32, .48, .64, .72, .80], vol=0.14), 0),
    (8, "carol-basse", LA5 + 5, phrase([3, 2, 3, 0, 3, 2, 3, 0], [0, .16, .24, .32, .48, .64, .72, .80], vol=0.13)
     + [(-12, 0, 0.17), (-14, .48, 0.17)], 0),
    (9, "carol-final", LA5 + 5, phrase([3, 2, 3, 0], [0, .20, .30, .40], vol=0.14) + [(-12, .72, 0.19)], 0),
    (10, "deck-the-halls", DO6, phrase([7, 5, 4, 2, 0, 2, 4, 0], [0, .24, .32, .48, .64, .80, .96, 1.12], vol=0.15), 0),
    (11, "we-wish-you", SOL5 + 12, phrase([-5, 0, 0, 2, 0, -1, -3], [0, .2, .4, .5, .6, .7, .8]), 0.3),
    # repertoire francais
    (12, "un-flambeau", SOL5 + 12, phrase([0, 0, 2, 4, 0, 2, 2, 4, 5, 2], [0, .11, .22, .33, .55, .66, .77, .88, .99, 1.21], vol=0.14), 0),
    (13, "les-anges", FA5 + 12, phrase([4, 4, 4, 7, 7, 5, 4], [0, .17, .34, .51, .68, .93, 1.02], vol=0.15), 0),
    (15, "vive-le-vent-couplet", DO6, phrase([-5, 4, 2, 0, -5], [0, .17, .34, .51, .68]), 0.4),
    (16, "vive-le-vent-couplet-2", DO6, phrase([-5, -5, -5, 4, 2, 0, -3], [0, .085, .17, .34, .51, .68, .85]), 0.4),
]


def clochette(buf, freq, t0, amp):
    i0 = int(t0 * SR)
    t = np.arange(len(buf) - i0) / SR
    attaque = np.minimum(1.0, t / 0.004)
    s = sum(a * np.exp(-t * DECAY * d) * np.sin(2 * np.pi * freq * r * t)
            for r, a, d in PARTIELS)
    buf[i0:] += amp * attaque * s


def grelots(buf, fin, vol, rng):
    """Grelots de traineau : petits eclats metalliques sur les croches."""
    t0, k = 0.0, 0
    while t0 < fin:
        i0 = int(t0 * SR)
        t = np.arange(min(len(buf) - i0, int(0.12 * SR))) / SR
        eclat = sum(rng.uniform(0.4, 1.0)
                    * np.sin(2 * np.pi * rng.uniform(3200, 7800) * t + rng.uniform(0, 6.28))
                    for _ in range(7))
        accent = 1.0 if k % 2 == 0 else 0.55
        buf[i0:i0 + len(t)] += 0.012 * vol * accent * eclat * np.exp(-t * 55)
        t0 += 0.17 * TEMPO
        k += 1


def synthese(tonique, notes, vol_grelots, graine):
    # une phrase longue garde une seconde de resonance apres sa derniere note
    fin_notes = max(t for _, t, _ in notes) * TEMPO
    buf = np.zeros(int(SR * max(DUREE, fin_notes + 1.0)))
    for intervalle, t0, amp in notes:
        clochette(buf, 440.0 * 2 ** ((tonique + intervalle) / 12), t0 * TEMPO, amp)
    if vol_grelots:
        fin = max(t for _, t, _ in notes) * TEMPO + 0.25
        grelots(buf, fin, vol_grelots, np.random.default_rng(graine))
    fondu = int(0.6 * SR)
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
    sortie = os.path.normpath(os.path.join(ici, "..", "sons", "noel"))
    os.makedirs(sortie, exist_ok=True)
    seuls = set(sys.argv[1:])
    filtre = "aecho=0.8:0.5:110|230:0.22|0.10,highpass=f=300"
    with tempfile.TemporaryDirectory() as tmp:
        for i, nom, tonique, notes, vol_grelots in RECETTES:
            if seuls and "%02d" % i not in seuls:
                continue
            wav = os.path.join(tmp, "s.wav")
            pcm = (synthese(tonique, notes, vol_grelots, i) * 32767).astype("<i2")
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
