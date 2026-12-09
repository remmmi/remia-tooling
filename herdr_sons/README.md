# herdr-sons — le son de herdr, pioché au hasard dans une bibliothèque

herdr joue un son quand un agent a fini ou attend dans un workspace en arrière-plan. Avec ce plugin,
ce son change à chaque fois : un démon le remplace, après chaque lecture, par un autre son de la
bibliothèque active. Deux bibliothèques viennent avec le plugin, des clochettes synthétiques :

- `noel` : 15 débuts de chants traditionnels (Vive le vent, Douce nuit, Mon beau sapin, Joy to the
  World, Carol of the Bells, Deck the Halls, We Wish You, Un flambeau Jeannette Isabelle, Les anges
  dans nos campagnes), certains avec des grelots ;
- `blues` : 12 accords et petites phrases (mi 7 #9, la 9, sol 13, tierce bleue, turnaround…).

**Poste de travail seulement** (laptop, desktop). Le son sort des haut-parleurs de la machine où
tourne le client herdr. Sur un VPS, l'`install.sh` constate l'absence de session graphique et ne pose
rien ; `remia-tooling` ne propose pas le plugin sur ces machines.

**VPS suivis par `herdr --remote`** : rien à y installer. Le son d'une notification venue du VPS est joué
par le client herdr du poste, avec le `config.toml` du poste ; la section `[ui.sound]` du VPS ne sert pas.
Le client lit ce réglage à son lancement : un `herdr --remote` ouvert avant la mise en place garde l'ancien
son jusqu'à ce qu'on le relance.

## Installer

```bash
claude plugin install herdr-sons@remia-tooling --config bibliotheque=noel
```

À la session suivante, le hook de démarrage lance `install.sh`. Prérequis : Linux, systemd
utilisateur, `python3`, herdr >= 0.9, un lecteur que herdr sait lancer (`paplay`, `pw-play`, `ffplay`,
`mpg123` ou `mpv`).

| Réglage | Valeurs | Effet |
|---|---|---|
| `bibliotheque` | `noel` (défaut), `blues`, ou le nom d'une bibliothèque à soi | le lien `~/.config/herdr/sounds/bibliotheque` pointe sur `bibliotheque-<nom>` |

## Ce qui est posé sur la machine

| Chemin | Contenu |
|---|---|
| `~/.config/herdr/sounds/bibliotheque-noel/`, `bibliotheque-blues/` | les sons du plugin ; un `.mp3` ajouté à la main y est pris aussi |
| `~/.config/herdr/sounds/bibliotheque` | lien vers la bibliothèque active |
| `~/.config/herdr/sounds/notification.mp3` | le prochain son, écrit par le démon |
| `~/.local/bin/herdr-son-aleatoire` | le démon (python3, sans dépendance) |
| `~/.config/systemd/user/herdr-son-aleatoire.service` | son unité, activée au login |
| `~/.config/herdr/config.toml` | une section `[ui.sound]` (`path = "sounds/notification.mp3"`) ajoutée entre marqueurs `# herdr-sons:start` / `# herdr-sons:end`, seulement s'il n'y en a pas déjà une |

## Comment le démon sait qu'il faut changer

Il surveille par inotify l'ouverture de `notification.mp3` et la création d'un fichier temporaire
`herdr-sound-*`. Trois secondes après, il copie un autre son de la bibliothèque à la place (jamais
deux fois de suite le même) et lance `herdr server reload-config`. Sans lecture détectée, il change
quand même toutes les 10 minutes. Journal : `journalctl --user -u herdr-son-aleatoire`, une ligne
« son suivant » par changement.

## Fichiers

| Fichier | Rôle |
|---|---|
| `herdr-son-aleatoire` | le démon |
| `units/herdr-son-aleatoire.service` | l'unité systemd utilisateur |
| `sons/noel/`, `sons/blues/` | les `.mp3`, tels qu'ils ont été validés à l'écoute |
| `gen/gen_noel.py`, `gen/gen_blues.py` | les générateurs (numpy, ffmpeg avec libmp3lame) : une ligne de `RECETTES` par son ; relancés, ils redonnent les mêmes `.mp3` à l'octet près |
| `install.sh` | mise en place, `--check`, `--uninstall` |
| `hooks/` | hook `SessionStart` : `install.sh` quand la version ou le réglage change |
| `skills/herdr-sons/SKILL.md` | la procédure pour l'agent : changer de bibliothèque, fabriquer et faire valider un son |
| `selftest.sh` | autotest dans un HOME jetable, sans son |

Les mélodies du dépôt sont du domaine public ou originales.

## Retirer

Désactiver le plugin dans `/plugin`, puis `./install.sh --uninstall`. Les sons ajoutés à la main et
les bibliothèques à soi restent en place.

## Versions

`version` de `.claude-plugin/plugin.json`, `VERSION` dans `herdr-son-aleatoire` et `version:` du skill,
montées ensemble (`tests/check.sh` le vérifie).

| Version | Changements |
|---|---|
| 1.0.2 | Fonctionne avec une variable `CDPATH` dans le shell : les scripts trouvent leur propre dossier par `CDPATH= cd --` (avant, `cd` affichait le chemin et le dossier calculé était faux). |
| 1.0.1 | Poste de travail : c'est le type de la session `Display` qui tranche (`x11`, `wayland`, `mir`) ; la session SSH d'un VPS, de type `tty`, ne compte plus. Cas `herdr --remote` documenté. |
| 1.0.0 | Première version : bibliothèques `noel` et `blues`, démon de pioche, mise en place réservée aux postes de travail. |
