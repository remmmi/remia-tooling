# herdr-ouvrir Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** un fichier cité par Claude dans un pane herdr s'ouvre sur le poste, par Ctrl+Maj+clic ou par une liste au clavier, en local, en `--remote` et en mode machine.

**Architecture:** un plugin `herdr-ouvrir` de la marketplace. Chaque machine pose une consigne (Claude cite en `file://<hostname>/chemin`) et un raccourci herdr qui ouvre une liste des fichiers cités. Le poste pose en plus un shim `xdg-open` qui passe les adresses cliquées à un relais : celui-ci retrouve l'hôte SSH, copie le fichier et l'ouvre avec l'application par défaut.

**Tech Stack:** bash pour le relais, le shim, l'installation et les tests ; python3 (bibliothèque standard, `curses`) pour la liste ; `ssh`, `scp`, `xdg-open`, `notify-send`, `herdr` 0.9.5.

**Spec:** `docs/superpowers/specs/2026-12-22-ouvrir-fichiers-cites-design.md`

## Global Constraints

- Dossier du plugin : `herdr_ouvrir/` ; nom du plugin : `herdr-ouvrir` ; version initiale `1.0.0`.
- Calquer `scpsend/` : `install.sh` avec `--check` et `--uninstall`, `hooks/setup.sh` qui appelle `hooks/plugin-setup.sh` (copie exacte de `lib/plugin-setup.sh`), `selftest.sh` dans un HOME jetable avec de faux binaires en tête de PATH, aucun accès réseau dans les tests.
- Scripts : `set -u`, `CDPATH= cd --` pour trouver leur dossier, option `--version`.
- Aucun emoji ni caractère décoratif dans le code, les messages et les fichiers.
- Le relais ne contacte que les hôtes de `~/.ssh/config` retenus par la règle de scpsend : premier nom de chaque ligne `Host`, sans jokers `* ? !`, sans `github.com`, `gitlab.com`, `bitbucket.org`, sans les noms de `~/.config/remia-tooling/scpsend/exclure`.
- Tout `ssh` et `scp` : `-o BatchMode=yes -o ConnectTimeout=6`.
- Taille maximale de copie : 50 Mo. Purge des copies de plus de 7 jours.
- Une copie n'est jamais exécutable (mode 600) ; les extensions `.desktop` et `.AppImage` sont refusées.
- Mieux vaut ne rien ouvrir que d'ouvrir le mauvais fichier.
- Raccourci herdr : `prefix+f`, type `popup` (`prefix+o` est pris par `open_notification_target`).
- Coffre Obsidian : lu dans `~/.config/obsidian/obsidian.json`, premier coffre dont le dossier existe ; sous-dossier `_herdr/`.
- Chemins posés : `~/.local/bin/herdr-ouvrir`, `~/.local/bin/herdr-ouvrir-liste`, `~/.local/bin/xdg-open` (poste), cache `~/.cache/herdr-ouvrir/`, journal `~/.cache/herdr-ouvrir/relais.log`.
- Variables d'autotest : `HERDR_OUVRIR_SSH_CONFIG`, `HERDR_OUVRIR_POSTE` (`1` ou `0`, force le constat de session graphique), `HERDR_OUVRIR_HOSTNAME`, `HERDR_OUVRIR_HERDR_CONFIG`.
- Ne rien commiter tant que l'utilisateur ne l'a pas demandé : les étapes « Commit » préparent le message et attendent son accord.

## Review Focus

1. Chemin avec espaces ou accents (`~/Téléchargements/a b.md`, encodé `%20`, `%C3%A9`) : ouvert, pas tronqué. Test en tâche 1.
2. Texte cliqué avec ponctuation collée (`fichier.md.`, `fichier.md,`, `(fichier.md)`) : la ponctuation est retirée seulement si le fichier n'existe pas avec. Test en tâche 1.
3. Hôte SSH injoignable pendant l'apprentissage des noms : les autres hôtes sont appris, délai total borné, pas de blocage du clic au-delà de 8 s. Test en tâche 2.
4. `config.toml` de herdr déjà muni d'un `[[keys.command]]` sur `prefix+f`, ou bloc herdr-ouvrir déjà présent : pas de doublon, pas d'écrasement, constat explicite. Test en tâche 5.
5. Adresse d'une machine dont le nom d'hôte contient des majuscules ou un domaine (`Srv1.example.net`) : comparaison insensible à la casse, sur le nom court et le nom complet. Test en tâche 2.

---

### Task 1: relais, analyse et ouverture locale

**Files:**
- Create: `herdr_ouvrir/.claude-plugin/plugin.json`
- Create: `herdr_ouvrir/bin/herdr-ouvrir`
- Create: `herdr_ouvrir/selftest.sh`

**Interfaces:**
- Produces: commande `herdr-ouvrir [--essayer] <texte>`. Code 0 : ouvert. Code 1 : reconnu mais refusé ou en échec (notification et ligne de journal). Code 3 : rien fait, le texte n'est pas pour le relais (seulement avec `--essayer`).
- Produces: `herdr-ouvrir --analyser <texte>` écrit sur une ligne `machine<TAB>chemin<TAB>ligne` (champs vides possibles) et sort 0, ou sort 3.

- [ ] **Step 1: essai Obsidian, à la main sur le poste**

Copier un `.md` dans `<coffre Obsidian>/_herdr/essai.md`, lancer `xdg-open 'obsidian://open?path=<chemin encodé>'`. Attendu : la note s'ouvre. Essayer aussi un `.md` hors coffre par `obsidian <chemin>`. Noter le résultat dans le README du plugin (section Obsidian). Si la copie dans le coffre ne s'ouvre pas, s'arrêter et le dire à l'utilisateur : le repli prévu est Sublime Text.

- [ ] **Step 2: écrire les tests d'analyse dans `selftest.sh`**

Faux `xdg-open`, `notify-send`, `subl` qui journalisent leurs arguments dans `$HOME/appels.log`. `HERDR_OUVRIR_HOSTNAME=poste`. Assertions sur `--analyser` :

| Entrée | Sortie attendue |
|---|---|
| `file://srv9/var/opt/p/a.txt` | `srv9`, `/var/opt/p/a.txt`, `` |
| `file:///home/u/a.md` | ``, `/home/u/a.md`, `` |
| `file://srv9/var/a.php:42:7` | `srv9`, `/var/a.php`, `42` |
| `file://srv9/var/a%20b/%C3%A9.md   ` (espaces de fin) | `srv9`, `/var/a b/é.md`, `` |
| `/home/u/a.md` | ``, `/home/u/a.md`, `` |
| `https://exemple.fr/x` | code 3 |
| `obsidian://open?path=x` | code 3 |

- [ ] **Step 3: écrire les tests d'ouverture locale**

Dans le HOME jetable, avec un coffre déclaré dans un faux `obsidian.json` :
- `herdr-ouvrir file:///<home>/a.txt` : `xdg-open <home>/a.txt` dans `appels.log`, code 0 ;
- `herdr-ouvrir file://poste/<home>/a.txt` (machine égale au nom du poste, casse différente `POSTE`) : même résultat ;
- `.md` hors coffre : copie présente dans `<coffre>/_herdr/a.md`, `xdg-open obsidian://open?path=...` appelé ;
- `.md` déjà dans le coffre : pas de copie, ouverture directe par `obsidian://` ;
- `a.php:42` avec `xdg-mime query default` simulé à `sublime_text.desktop` : `subl <chemin>:42` appelé ;
- `x.desktop` : code 1, `notify-send` appelé, rien d'ouvert ;
- fichier absent avec `--essayer` : code 3 ; sans `--essayer` : code 1 ;
- `a b.md` avec espace, et `(a.txt)`, `a.txt.`, `a.txt,` quand seul `a.txt` existe : `a.txt` ouvert.

- [ ] **Step 4: lancer, constater l'échec**

Run: `bash herdr_ouvrir/selftest.sh`
Expected: lignes `KO`, code non nul.

- [ ] **Step 5: écrire `plugin.json` et `bin/herdr-ouvrir` (partie locale)**

Fonctions : `analyser(texte)`, `nom_poste()` (`HERDR_OUVRIR_HOSTNAME` sinon `hostname`, comparé en minuscules, nom court et nom complet), `ouvrir_local(chemin, ligne)`, `coffre_obsidian()`, `echec(message)` (journal + `notify-send`). Journal : une ligne horodatée par appel avec le texte reçu et l'issue.

- [ ] **Step 6: lancer, constater la réussite**

Run: `bash herdr_ouvrir/selftest.sh`
Expected: que des `ok`, code 0.

- [ ] **Step 7: Commit** (message : `herdr-ouvrir : relais, analyse des adresses et ouverture locale`)

### Task 2: relais, fichiers d'une autre machine

**Files:**
- Modify: `herdr_ouvrir/bin/herdr-ouvrir`
- Modify: `herdr_ouvrir/selftest.sh`

**Interfaces:**
- Consumes: `analyser`, `ouvrir_local`, `echec` de la tâche 1.
- Produces: `herdr-ouvrir --hotes` liste les hôtes retenus, un par ligne. Cache des noms : `~/.cache/herdr-ouvrir/machines`, lignes `nom<TAB>hôte`. Copies : `~/.cache/herdr-ouvrir/<hôte>/<chemin absolu>`.

- [ ] **Step 1: écrire les tests**

Faux `ssh` et `scp` : le faux `ssh <hôte> ...` répond selon un dossier `$T/machines/<hôte>/` qui tient lieu de disque distant et un fichier `nom` par hôte ; un hôte `mort` dort 30 s. `~/.ssh/config` de test : `alpha`, `beta beta-alias`, `mort`, `github.com`, `*.interne`.
- `--hotes` : `alpha`, `beta`, `mort`, rien d'autre ; avec `beta` dans `scpsend/exclure` : sans `beta` ;
- adresse `file://srv-beta/var/a.txt` (nom de `beta`) : apprentissage, `machines` contient `srv-beta<TAB>beta`, fichier copié en mode 600 dans le cache, `xdg-open` de la copie, durée totale inférieure à 8 s malgré `mort` ;
- second appel : aucun `ssh ... hostname` de plus dans le journal du faux ssh ;
- nom `Srv-Beta.example.net` quand l'hôte répond `srv-beta` : reconnu ;
- nom inconnu de tous : code 1, aucun `scp` ;
- fichier distant de 60 Mo (taille annoncée par le faux `stat`) : code 1, aucun `scp` ;
- adresse coupée `file://srv-beta/var/docs/rapp` avec un seul `rapport-2026.md` dans `/var/docs` : il est copié et ouvert ; avec `rapport-a.md` et `rapport-b.md` : code 1, rien d'ouvert ;
- copie de plus de 7 jours dans le cache (date forcée par `touch -d`) : supprimée après un appel ;
- `.md` distant : la copie du cache est ensuite traitée comme en tâche 1 (dépôt dans `_herdr/`).

- [ ] **Step 2: lancer, constater l'échec** (`bash herdr_ouvrir/selftest.sh`, des `KO`)

- [ ] **Step 3: implémenter**

Fonctions : `hotes()` (règle de scpsend, `HERDR_OUVRIR_SSH_CONFIG`), `hote_de(nom)` (cache, sinon `apprendre()` : un `ssh <hôte> hostname` par hôte en parallèle, attente bornée à 7 s, puis relecture), `distant_stat(hôte, chemin)` (un seul `ssh` qui rend taille et type, ou la liste du dossier parent filtrée par préfixe si le chemin n'existe pas), `rapatrier(hôte, chemin)`, `purger()`. Tout chemin envoyé à un shell distant passe par `printf %q`.

- [ ] **Step 4: lancer, constater la réussite**

- [ ] **Step 5: Commit** (message : `herdr-ouvrir : fichiers distants, noms de machines appris depuis ~/.ssh/config`)

### Task 3: shim xdg-open

**Files:**
- Create: `herdr_ouvrir/bin/herdr-ouvrir-xdg`
- Modify: `herdr_ouvrir/selftest.sh`

**Interfaces:**
- Consumes: `herdr-ouvrir --essayer <texte>` et ses codes 0, 1, 3.
- Produces: script à poser sous le nom `~/.local/bin/xdg-open`.

- [ ] **Step 1: écrire les tests**

Faux `/usr/bin/xdg-open` (chemin du vrai réglable par `HERDR_OUVRIR_VRAI_XDG`), faux `herdr`.
- un argument `https://...` : le vrai est appelé avec les arguments intacts, le relais non ;
- deux arguments : le vrai est appelé tel quel ;
- `file://srv9/...` : relais appelé ; code 0 ou 1 : le vrai n'est pas appelé ; code 3 : le vrai est appelé ;
- chemin relatif `docs/a.md` quand le faux `herdr pane current` annonce un `cwd` où ce fichier existe : ouvert ; sinon le vrai est appelé avec l'argument d'origine ;
- pas de boucle : le relais, lancé par le shim, appelle le vrai `xdg-open` et non le shim.

- [ ] **Step 2: lancer, constater l'échec**

- [ ] **Step 3: implémenter le shim, et dans le relais la résolution d'un chemin relatif contre le `cwd` de `herdr pane current` (champ `result.pane.cwd`) ; le relais appelle le vrai `xdg-open` par son chemin absolu**

- [ ] **Step 4: lancer, constater la réussite**

- [ ] **Step 5: Commit** (message : `herdr-ouvrir : shim xdg-open, chemins relatifs résolus contre le pane local`)

### Task 4: consigne de début de session

**Files:**
- Create: `herdr_ouvrir/hooks/consigne.sh`
- Create: `herdr_ouvrir/hooks/hooks.json`
- Create: `herdr_ouvrir/hooks/setup.sh`
- Create: `herdr_ouvrir/hooks/plugin-setup.sh` (copie de `lib/plugin-setup.sh`)
- Modify: `herdr_ouvrir/selftest.sh`, `tests/check.sh`

**Interfaces:**
- Produces: `consigne.sh` écrit sur la sortie standard un JSON `hookSpecificOutput.additionalContext` pour `SessionStart`.

- [ ] **Step 1: écrire les tests**

- hors herdr (`HERDR_ENV` absent) : sortie vide, code 0 ;
- sous herdr, `HERDR_OUVRIR_HOSTNAME=srv1` : JSON valide, le contexte contient `file://srv1/` et les trois règles ;
- `tests/check.sh` vérifie que `herdr_ouvrir/hooks/plugin-setup.sh` est identique à `lib/plugin-setup.sh`.

- [ ] **Step 2: lancer, constater l'échec**

- [ ] **Step 3: implémenter**

Texte de la consigne, à reprendre tel quel avec le nom substitué :

```
Fichiers cités : quand tu cites un fichier que l'utilisateur peut vouloir ouvrir, écris son adresse
complète sous la forme file://<NOM>/chemin/absolu (ajoute :ligne si utile). Règles : toujours le
chemin absolu ; l'adresse seule sur sa ligne dès qu'elle dépasse une soixantaine de caractères ;
aucune ponctuation ni mise en forme collée à l'adresse. L'utilisateur l'ouvre par Ctrl+Maj+clic.
```

`hooks.json` : `setup.sh` (timeout 60) puis `consigne.sh` (timeout 5), sur le modèle de `usec/hooks/hooks.json`.

- [ ] **Step 4: lancer, constater la réussite** (`bash herdr_ouvrir/selftest.sh` et `bash tests/check.sh`)

- [ ] **Step 5: Commit** (message : `herdr-ouvrir : consigne file://<machine>/chemin en début de session`)

### Task 5: liste au clavier et mise en place

**Files:**
- Create: `herdr_ouvrir/bin/herdr-ouvrir-liste` (python3)
- Create: `herdr_ouvrir/install.sh`
- Modify: `herdr_ouvrir/selftest.sh`

**Interfaces:**
- Consumes: `herdr-ouvrir <chemin>` (tâches 1 à 3).
- Produces: `herdr-ouvrir-liste --extraire <cwd>` lit un texte sur l'entrée standard et écrit les chemins absolus existants, le plus récemment cité en premier, sans doublon, avec `:ligne` conservé. `herdr-ouvrir-liste` sans argument : interface.
- Produces: `install.sh`, `install.sh --check`, `install.sh --uninstall`.

- [ ] **Step 1: écrire les tests d'extraction**

Texte d'entrée contenant, dans cet ordre : `docs/a.md`, `./src/b.php:42`, `~/c.txt`, `/abs/d.png`, `file://srv/abs/e.md`, `inexistant/x.md`, de nouveau `docs/a.md`, une URL `https://x.fr/y.html`, un chemin collé à une parenthèse `(docs/a.md)`. Avec `cwd` et HOME jetables où a, b, c, d, e existent. Sortie attendue, dans l'ordre : `docs/a.md` résolu, `e.md`, `d.png`, `c.txt`, `b.php:42` ; ni l'inexistant ni l'URL.

- [ ] **Step 2: écrire les tests de mise en place**

`HERDR_OUVRIR_HERDR_CONFIG` vers un `config.toml` jetable, faux `herdr` dont `server reload-config` rend un diagnostic vide ou une erreur selon un fichier témoin.
- `HERDR_OUVRIR_POSTE=0` : binaires posés, bloc ajouté à `config.toml` entre `# herdr-ouvrir debut` et `# herdr-ouvrir fin` avec `key = "prefix+f"`, pas de `~/.local/bin/xdg-open` ;
- `HERDR_OUVRIR_POSTE=1` : en plus `~/.local/bin/xdg-open` identique à `bin/herdr-ouvrir-xdg` ;
- second lancement : un seul bloc ;
- `config.toml` contenant déjà un `[[keys.command]]` sur `prefix+f` hors bloc : bloc non ajouté, message explicite, code 0 ;
- diagnostic d'erreur au rechargement : `config.toml` remis à l'identique de la copie, code non nul ;
- un `~/.local/bin/xdg-open` étranger (ni le nôtre ni celui de `ctrlmajMDTerm`, reconnu à `mdterm-open` dans son texte) : non écrasé, signalé ;
- `--check` : ne modifie rien, liste chaque élément en `[ok]` ou `[!!]` ;
- `--uninstall` : bloc retiré, binaires et shim retirés, `config.toml` rechargé.

- [ ] **Step 3: lancer, constater l'échec**

- [ ] **Step 4: implémenter l'extraction et l'interface**

Source : `herdr pane read "$HERDR_ACTIVE_PANE_ID" --source recent-unwrapped --lines 2000`, `cwd` : `HERDR_ACTIVE_PANE_CWD`. Interface `curses` conforme au croquis de la spec, sans la colonne d'heure (herdr ne date pas les lignes) : flèches, filtre par saisie, Entrée, `c` (OSC 52 écrit sur `/dev/tty`), Échap. Liste vide : message, fermeture après 2 s. Entrée avec session graphique : `herdr-ouvrir <chemin>`. Sans session graphique : étape 6.

- [ ] **Step 5: implémenter `install.sh` sur le modèle de `scpsend/install.sh`**

Constat de poste : même fonction que scpsend, forcée par `HERDR_OUVRIR_POSTE`. Bloc de raccourci : `type = "popup"`, `command = "herdr-ouvrir-liste"` par chemin absolu, `width = "80%"`, `height = "60%"`.

- [ ] **Step 6: essai serveur vers poste, borné à une heure**

Critère de la spec : au plus un geste après Entrée, sans démon sur le poste. Essayer dans cet ordre depuis un pane d un serveur : une notification herdr portant l'adresse (`herdr notification`), puis le presse-papier OSC 52 avec un raccourci de bureau lançant `herdr-ouvrir "$(presse-papier)"`. Si aucun ne tient le critère, implémenter le repli de la spec : la liste efface l'écran, affiche `file://<hostname>/<chemin>` seule sur une ligne, copie cette adresse dans le presse-papier, et attend une touche. Consigner le résultat dans le README.

- [ ] **Step 7: lancer, constater la réussite** (`bash herdr_ouvrir/selftest.sh`)

- [ ] **Step 8: Commit** (message : `herdr-ouvrir : liste des fichiers cités sur prefix+f, mise en place et retrait`)

### Task 6: marketplace, documentation, validation réelle, retrait de ctrlmajMDTerm

**Files:**
- Create: `herdr_ouvrir/README.md`, `herdr_ouvrir/skills/herdr-ouvrir/SKILL.md`
- Modify: `.claude-plugin/marketplace.json`, `README.md`, `remia/bin/remia-tooling` et `remia/skills/remia-tooling/SKILL.md` (là où la liste des plugins est énumérée), `tests/check.sh`
- Delete: `ctrlmajMDTerm/` (dernière étape, après accord)

- [ ] **Step 1: inscrire le plugin**

Entrée `herdr-ouvrir` dans `marketplace.json` (`"source": "./herdr_ouvrir"`), ligne dans le tableau du README racine, ajout aux énumérations de plugins de `remia`. `SKILL.md` court : quand le déclencher (« le clic n'ouvre pas le fichier », « ouvre ce fichier sur mon poste », « la liste des fichiers cités »), comment diagnostiquer (`install.sh --check`, journal du relais), les limites connues.

- [ ] **Step 2: README du plugin**

Sections : usage (clic, liste), ce qui est posé, quels hôtes, Obsidian, limites (consigne non garantie, lignes Read et Edit, adresses coupées), diagnostic, retrait. Reprendre les pièges 1, 5, 9 et 10 du README de `ctrlmajMDTerm`, qui restent vrais.

- [ ] **Step 3: lancer toute la vérification du dépôt**

Run: `bash tests/check.sh && bash herdr_ouvrir/selftest.sh`
Expected: code 0.

- [ ] **Step 4: validation réelle sur le poste, avec l'utilisateur**

`bash herdr_ouvrir/install.sh` sur le poste, puis dans une session neuve sous herdr local : faire citer un `.md`, une image, un `.php:42`, un PDF ; Ctrl+Maj+clic sur chacun ; `prefix+f` puis Entrée. Juge : `~/.cache/herdr-ouvrir/relais.log` et ce qui s'ouvre à l'écran.

- [ ] **Step 5: validation réelle sur un serveur, avec l'utilisateur**

Copier le dossier du plugin sur le serveur et y lancer `install.sh` (accord de l'utilisateur requis : cela modifie sa config herdr). Session neuve sur ce serveur, vue en mode machine puis en `--remote` : mêmes quatre types, clic puis liste. Vérifier que l adresse porte le nom que le serveur se donne et que le poste retrouve son hôte SSH.

- [ ] **Step 6: retirer `ctrlmajMDTerm`, après accord de l'utilisateur**

Poste : `~/.local/bin/mdterm-open`, `~/.local/share/applications/mdterm-handler.desktop`, `~/.config/herdr-mdterm/`. Serveurs où il était installé : `~/.local/bin/herdr-open-md`, `mdlink` (le binaire `mdterm` reste). Dépôt : dossier `ctrlmajMDTerm/` et ses mentions dans le README racine.

- [ ] **Step 7: Commit** (message : `herdr-ouvrir 1.0.0 : plugin de la marketplace, ctrlmajMDTerm retiré`)
