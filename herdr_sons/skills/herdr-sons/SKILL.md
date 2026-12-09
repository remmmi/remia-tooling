---
name: herdr-sons
description: >
  Le son que herdr joue quand un agent a fini ou attend, sur un POSTE DE TRAVAIL (laptop, desktop) :
  il change à chaque fois, pioché au hasard dans une bibliothèque de clochettes (Noël, blues, ou la
  sienne). Déclenche sur « le bruit quand Claude a fini », « le son de herdr », « change le son de
  notification », « passe en blues », « remets Noël », « ajoute un son », « fais-moi une bibliothèque
  de sons », « le son ne change plus », « coupe le son de herdr », et sur toute demande de fabriquer,
  écouter, valider ou retirer un son de notification. Jamais sur un VPS : pas de haut-parleur, ne pas
  installer, ne pas proposer.
version: 1.0.2
---

# herdr-sons

herdr joue un son quand un agent change d'état dans un workspace en arrière-plan. Il lit **un seul
fichier** (`[ui.sound] path` de `~/.config/herdr/config.toml`). Le plugin fait de ce fichier une
pioche : après chaque lecture, le démon `herdr-son-aleatoire` le remplace par un autre son de la
bibliothèque active.

**Poste de travail seulement.** Le son sort des haut-parleurs de la machine où tourne le client herdr.
Sur un VPS (pas de session graphique) l'`install.sh` ne pose rien, et `remia-tooling` ne propose pas
le plugin. Ne jamais l'y installer ni l'y proposer.

Un VPS suivi par `herdr --remote` n'a besoin de rien : le son de ses notifications est joué par le client
herdr du poste, avec le `config.toml` du poste (la section `[ui.sound]` du VPS ne sert pas). Si un VPS
sonne encore l'ancien son, son client `herdr --remote` date d'avant la mise en place : le relancer.

## Où sont les choses

| Chemin | Rôle |
|---|---|
| `~/.config/herdr/sounds/bibliotheque-<nom>/` | une bibliothèque : des `.mp3`, un par son (`noel` et `blues` viennent du plugin) |
| `~/.config/herdr/sounds/bibliotheque` | lien vers la bibliothèque active |
| `~/.config/herdr/sounds/notification.mp3` | le son que herdr jouera la prochaine fois (écrit par le démon) |
| `~/.local/bin/herdr-son-aleatoire` | le démon |
| `~/.config/systemd/user/herdr-son-aleatoire.service` | son unité |

Le démon change de son 3 s après une lecture (il surveille l'ouverture de `notification.mp3` et la
création d'un `herdr-sound-*` temporaire), et à défaut toutes les 10 minutes ; il ne rejoue jamais
deux fois de suite le même, puis lance `herdr server reload-config`.

## Gestes

| Demande | Geste |
|---|---|
| changer de bibliothèque pour de bon | réglage `bibliotheque` du plugin : `echo '{"bibliotheque":"blues"}' \| claude plugin configure herdr-sons@remia-tooling --values-stdin`, effet à la session suivante |
| changer tout de suite | `ln -sfn bibliotheque-blues ~/.config/herdr/sounds/bibliotheque` (le démon suit au prochain changement de son) ; régler aussi le plugin, sinon la prochaine mise en place revient à son réglage |
| écouter un son | `ffplay -nodisp -autoexit -loglevel error <fichier>` (ou `pw-play`, `paplay`) |
| retirer un son | supprimer son `.mp3` de la bibliothèque |
| ajouter un son à soi | poser un `.mp3` dans la bibliothèque ; le démon le prend sans redémarrage |
| une bibliothèque à soi | dossier `~/.config/herdr/sounds/bibliotheque-<nom>/`, puis réglage `bibliotheque` = `<nom>` |
| couper le son de herdr | `enabled = false` sous `[ui.sound]` dans `~/.config/herdr/config.toml`, puis `herdr server reload-config` |
| diagnostic | `"$CLAUDE_PLUGIN_ROOT/install.sh" --check` ; `journalctl --user -u herdr-son-aleatoire -n 20` (une ligne « son suivant » par changement) |

## Fabriquer des sons

Les sons du plugin sortent de deux générateurs, `gen/gen_noel.py` et `gen/gen_blues.py` (numpy et
ffmpeg avec libmp3lame) : une ligne de `RECETTES` par son. Pour un son destiné à tout le monde,
ajouter la recette dans le dépôt, relancer le générateur, commiter le `.mp3`. Pour un son local,
copier le générateur à côté de la bibliothèque et changer son dossier de sortie.

Ce qui a été appris en les réglant à l'oreille avec l'utilisateur :

- **Niveau** : `CRETE_DB = -11` dans le générateur, soit environ -14 dB de crête dans le mp3. Plus
  fort sature sur des haut-parleurs de laptop.
- **Peu de notes** : 4 à 8 pour un accord ou un motif, jamais un arpège de 16 notes. « Less is more ».
- **Durée** : 1,8 s pour un accord, 3 s au plus pour une mélodie.
- **Une mélodie connue se joue à son vrai tempo.** Comprimée pour tenir en 2 s, elle devient
  méconnaissable ; mieux vaut ses 5 ou 6 premières notes au bon rythme. Relever les notes et les
  durées sur une partition (MIDI, ABC), pas de mémoire.
- **Un couplet récité** sur une note répétée ne se reconnaît pas sans les paroles : prendre le refrain.
- **Le timbre de clochette** a des harmoniques non accordées : une tierce peut sembler fausse alors
  que les notes sont justes. Le dire plutôt que de retoucher les notes.
- **Droits** : dans le dépôt (public), seulement des mélodies du domaine public ou originales. Un
  motif d'une œuvre protégée reste sur la machine de l'utilisateur.

## Faire valider

Un son n'entre dans une bibliothèque qu'après écoute. Un par un : jouer le son, puis poser la question
(garder, rejouer, retoucher, jeter) en nommant le son et ses notes, et appliquer la réponse avant de
passer au suivant. Une remarque de timbre ou de tempo (« plus tinté », « moins pressé ») vaut pour
toute la bibliothèque : régler le générateur, pas le son seul.

## Retirer

Désactiver le plugin dans `/plugin`, puis `"$(remia-tooling path)/herdr_sons/install.sh" --uninstall` :
unité, démon, sons du plugin, lien et section `[ui.sound]` posée par le plugin partent ; les sons
ajoutés à la main restent.
