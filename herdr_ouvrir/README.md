# herdr-ouvrir — ouvrir sur le poste les fichiers que Claude cite dans herdr

Claude cite un fichier dans un pane herdr : un Ctrl+Maj+clic sur son adresse l'ouvre sur le poste de
travail, dans l'application par défaut du bureau. Le fichier peut être sur le poste ou sur un serveur,
et la session regardée en herdr local, en `herdr --remote` ou en mode machine : le geste est le même.

Quand le clic ne peut pas aboutir (chemin court, adresse coupée), une liste au clavier donne le même
résultat : touche préfixe de herdr, puis `f`.

## Utilisation

**Le clic.** En début de session, Claude reçoit la consigne de citer les fichiers sous la forme
`file://<machine>/chemin/absolu`, où `<machine>` est le nom que la machine se donne (`hostname`).
Ctrl+Maj+clic sur l'adresse :

- la machine est le poste : le fichier est ouvert ;
- la machine est un serveur : le fichier est copié dans `~/.cache/herdr-ouvrir/<hôte>/`, puis la copie
  est ouverte. C'est une copie : ce qu'on y modifie ne repart pas sur le serveur. Elle est refaite à
  chaque clic.

**La liste.** Préfixe herdr puis `f` (`Ctrl+b` puis `f` avec le préfixe par défaut) : un popup liste les
fichiers cités dans le pane actif qui existent vraiment, le plus récemment cité en haut. Flèches pour
choisir, saisie pour filtrer, Entrée pour ouvrir, Tab pour copier le chemin dans le presse-papier du
poste, Échap pour fermer. Sur le poste, Entrée ouvre le fichier. Sur un serveur, rien ne permet
d'atteindre le poste depuis le popup : Entrée affiche l'adresse seule sur sa ligne, prête pour le
Ctrl+Maj+clic, et la met dans le presse-papier.

**Adresse sans nom de machine.** `file:///chemin` ou un chemin complet nu (les lignes Read, Write et
Edit de Claude Code, un Claude qui oublie le nom) : si le fichier n'est pas sur le poste, le relais pose
la question à tous les hôtes acceptés en même temps, 7 secondes au plus. Un seul le possède : il est
copié et ouvert. Plusieurs le possèdent : rien n'est ouvert, la notification les nomme. Le clic marche
donc aussi vers un serveur où le plugin n'est pas installé.

Un suffixe `:ligne` est transmis à Sublime Text quand c'est l'application par défaut du fichier.

## Installer

```bash
claude plugin install herdr-ouvrir@remia-tooling
```

Sur chaque machine : le poste et les serveurs. À la session suivante le hook de démarrage lance
`install.sh`, qui constate où il tourne. Rien à déclarer : les serveurs sont ceux de `~/.ssh/config`.

## Quels hôtes

Le relais du poste ne contacte que les hôtes de `~/.ssh/config`, avec la règle de scpsend : le premier
nom de chaque ligne `Host`, sans les motifs à joker, sans les forges (`github.com`, `gitlab.com`,
`bitbucket.org`), sans les noms de `~/.config/remia-tooling/scpsend/exclure`. Un hôte ajouté est
utilisable aussitôt.

Une adresse porte le nom que le serveur se donne, pas son alias SSH. À la première adresse d'un nom
inconnu, le relais demande son nom à chaque hôte (`ssh <hôte> hostname`, en parallèle, 7 secondes au
plus) et garde la correspondance dans `~/.cache/herdr-ouvrir/machines`. Un nom qu'aucun hôte ne porte
n'ouvre rien : un texte affiché ne peut pas faire partir un `ssh` vers une machine arbitraire.

## Ce qui est posé

| Chemin | Contenu | Où |
|---|---|---|
| `~/.local/bin/herdr-ouvrir` | le relais : adresse, hôte, copie, ouverture | partout |
| `~/.local/bin/herdr-ouvrir-liste` | la liste des fichiers cités | partout |
| bloc `# herdr-ouvrir debut` … `# herdr-ouvrir fin` de `~/.config/herdr/config.toml` | le raccourci `prefix+f` (popup) ; la config d'avant est gardée dans `config.toml.avant-herdr-ouvrir` | partout |
| `~/.local/bin/xdg-open` | le shim du clic : adresses `file://` et chemins au relais, tout le reste au vrai `xdg-open` | poste |
| `~/.cache/herdr-ouvrir/` | copies (purgées après 7 jours), `machines`, `relais.log` | poste |
| `<coffre Obsidian>/_herdr/` | copies des `.md` hors coffre (purgées après 7 jours) | poste |

## Obsidian

Obsidian n'ouvre que les notes de ses coffres. Un `.md` déjà dans un coffre est ouvert tel quel. Un
`.md` venu d'ailleurs est copié dans `_herdr/<origine>/<chemin>` du premier coffre déclaré dans
`~/.config/obsidian/obsidian.json`, puis ouvert par `obsidian://open?path=` (vérifié avec
Obsidian 1.15.1). Sans coffre, le `.md` part à l'application par défaut.

## Garde-fous

- copie limitée à 50 Mo ;
- une copie n'est jamais exécutable (mode 600) ; les `.desktop` et `.AppImage` sont refusés ;
- un dossier distant n'est pas copié ;
- adresse coupée au bord de la ligne : rattrapée seulement si un seul fichier du dossier commence par
  le texte reçu ; sinon rien n'est ouvert ;
- tout refus donne une notification de bureau et une ligne dans `relais.log`.

## Limites

- La citation en `file://` est une consigne donnée à Claude, pas une garantie. Les lignes que Claude
  Code écrit lui-même (Read, Edit) gardent leurs chemins courts : sur le poste, un chemin relatif cliqué
  est tenté contre le dossier du pane actif du herdr local ; ailleurs, passer par la liste.
- C'est le terminal graphique qui décide quel texte est cliquable. Mesuré avec Ghostty 1.1.3 : une
  adresse `file://machine/chemin` sur une seule ligne arrive entière ; sur deux lignes elle arrive
  coupée ; `machine:pane:/chemin` perd la machine ; `docs/x.md` arrive faussé.
- La liste lit ce que herdr garde du pane (`herdr pane read`). Avec l'affichage plein écran de Claude
  Code, c'est ce qui est à l'écran, pas tout l'historique de la session.
- En mode machine, les raccourcis d'un pane distant sont ceux de la config herdr du serveur : le plugin
  doit y être installé pour que `prefix+f` y réponde.

## Pièges

1. **PATH du terminal graphique** : lancé par la session graphique, il n'a pas toujours `~/.local/bin`
   avant `/usr/bin`, et le shim n'est alors jamais appelé. Correctif :
   `sudo ln -sf ~/.local/bin/xdg-open /usr/local/bin/xdg-open` (annuler : `sudo rm`).
2. **Ctrl+clic seul ne suffit pas** : herdr et Claude Code captent la souris. Le geste est
   Ctrl+Maj+clic (validé avec Ghostty).
3. **Un surlignage au survol ne prouve rien.** Seul juge : une ligne dans
   `~/.cache/herdr-ouvrir/relais.log` à l'heure du clic.
4. **ssh multiplexé** : les copies ne laissent pas forcément de ligne `Accepted` dans les journaux sshd
   du serveur.

## Vérifier

```bash
"$(remia-tooling path)/herdr_ouvrir/install.sh" --check
tail ~/.cache/herdr-ouvrir/relais.log
herdr-ouvrir --hotes
```

## Retirer

Plugin désactivé : `"$(remia-tooling path)/herdr_ouvrir/install.sh" --uninstall` (scripts, shim,
raccourci). Le cache et le dossier `_herdr/` du coffre restent : `rm -r ~/.cache/herdr-ouvrir`.

## Versions

| Version | Changement |
|---|---|
| 1.0.2 | Apprentissage des noms de machine : le relais attend la réponse de tous les hôtes (7 s au plus) au lieu d'abandonner dès qu'un seul a fini ; un hôte qui refuse vite ne fait plus rater les autres (« machine inconnue »). |
| 1.0.1 | Adresse sans nom de machine (`file:///chemin`, chemin nu) introuvable sur le poste : cherchée sur les hôtes, ouverte si un seul la possède. La consigne interdit `file:///`. |
| 1.0.0 | Première version : consigne `file://machine/chemin`, relais du clic, liste sur `prefix+f`. Remplace `ctrlmajMDTerm`. |
