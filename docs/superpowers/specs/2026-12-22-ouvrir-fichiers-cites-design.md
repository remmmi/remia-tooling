# Ouvrir les fichiers cités par Claude dans herdr — design

Date : 2026-12-22. Statut : **approuvé** le 2026-12-22. Plan : `docs/superpowers/plans/2026-12-22-herdr-ouvrir.md`.

## But

Quand une session Claude Code, dans un pane herdr, cite un fichier, l'utilisateur l'ouvre sur son
poste de travail en un geste, quel que soit le type du fichier et quelle que soit la machine où il
se trouve. Trois façons de regarder une session doivent marcher pareil : herdr local,
`herdr --remote <hôte>`, et le mode machine (`herdr machine add`).

Critère de réussite : un Ctrl+Maj+clic sur un fichier cité par Claude l'ouvre sur le poste dans
l'application par défaut du bureau ; quand le clic ne peut pas aboutir, trois touches au clavier
donnent le même résultat.

## Pourquoi l'existant ne suffit pas

`ctrlmajMDTerm` relaie déjà le Ctrl+Maj+clic, mais son journal `~/.cache/xdg-open-shim.log` compte
13 clics perdus. Le terminal graphique (Ghostty) ne transmet que le texte sous la souris, donc le
relais du poste ignore :

- le dossier de travail de la session : un chemin relatif est introuvable ;
- la machine : elle est devinée d'après le début du chemin (`/home/<user>/`), ce qui exclut
  `/var/opt/...`, `/var/www/...` ;
- tout ce qui n'est pas un `.md`.

## Ce qui a été mesuré (2026-12-22, Ghostty 1.1.3, herdr 0.9.5)

Quatre formes affichées par Claude, Ctrl+Maj+clic sur chacune, lecture du journal du relais :

| Forme affichée | Texte reçu par le relais | Verdict |
|---|---|---|
| `file://srv9/var/opt/p/essai-un.txt` | l'adresse entière | bon |
| même forme, plus longue que la ligne | coupée au bord de la ligne | incomplet |
| `srv9:w3:pW:/var/opt/p/essai-trois.txt` | `/var/opt/p/essai-trois.txt` | machine perdue |
| `docs/specs/essai-quatre.txt` | `/specs/essai-quatre.txt` | chemin faux |

Raccourcis herdr (`[[keys.command]]`) :

- en mode machine, un raccourci de la config du poste ne se déclenche pas sur un pane distant ;
- un raccourci de la config du serveur se déclenche, avec la touche préfixe du poste, et reçoit
  `HERDR_ACTIVE_PANE_ID` et `HERDR_ACTIVE_PANE_CWD` du pane distant ;
- l'API locale (`herdr api snapshot`) ne liste pas les panes des machines distantes ;
- `herdr --machine <nom> pane list` et `pane read` atteignent les panes distants depuis le poste.

Bureau du poste : `text/markdown` -> Obsidian, images -> Eye of MATE, `text/plain` -> Sublime Text,
PDF -> Atril. C'est le réglage voulu par l'utilisateur : aucune table d'applications à maintenir,
`xdg-open` suffit.

## Buts, non-buts, anti-buts

Buts : ouvrir sur le poste, tous types de fichiers, les trois modes herdr, un seul comportement.

Non-buts : éditer un fichier distant (le poste ouvre une copie) ; ouvrir dans un pane herdr ;
modifier herdr ou Claude Code ; ouvrir automatiquement ce que Claude cite.

Anti-buts : une table machine/préfixe à tenir à la main ; un geste différent selon le mode herdr ;
un relais qui ouvre le mauvais fichier plutôt que de ne rien ouvrir.

## Approches considérées

1. **Tout décider côté poste, en améliorant `ctrlmajMDTerm`.** Écartée : le poste ne connaît ni le
   dossier de travail ni la machine, et en mode machine herdr ne les lui donne pas.
2. **Liste au clavier seule, côté serveur.** Fiable partout (mesuré), mais ce n'est pas le geste
   demandé, et elle ne règle pas à elle seule l'arrivée du fichier sur le poste.
3. **Adresse `file://<machine>/chemin/absolu` écrite par Claude, relais sur le poste, liste au
   clavier en filet.** Retenue : c'est la seule forme qui arrive au relais avec la machine dedans
   (mesuré), elle ne dépend pas du mode herdr, et le filet couvre ce que le clic rate.

Aussi écartés : les liens OSC 8 de Claude Code (herdr n'est pas reconnu comme terminal compatible,
et un lien vers un chemin distant demande le même relais) ; les `link_handlers` des plugins herdr
(URL cliquées seulement, capture souris requise).

## Conception

Un nouveau plugin de la marketplace, `herdr-ouvrir` (choix du rédacteur : herdr-vues n'a pas de
hook et son objet est d'ouvrir des panes, pas des applications du poste). `ctrlmajMDTerm` est
retiré une fois le plugin validé sur le poste et sur un serveur.

### 1. La consigne (toutes les machines)

Un hook `SessionStart` injecte dans la session : citer chaque fichier sous la forme
`file://<machine>/chemin/absolu`, seul sur sa ligne quand l'adresse dépasse la largeur utile, sans
ponctuation collée à la fin.

`<machine>` est le nom que la machine se donne elle-même (`hostname`). Aucun fichier de
configuration : le hook le lit au démarrage. Le poste reconnaît son propre nom et ouvre en local ;
pour un autre nom, il retrouve seul l'hôte SSH correspondant, voir le relais.

C'est une consigne, pas une garantie : Claude peut l'oublier, et les lignes que Claude Code écrit
lui-même (Read, Edit) gardent leurs chemins courts. La pièce 3 couvre ces cas.

### 2. Le relais (poste)

Remplace le shim `xdg-open` de `ctrlmajMDTerm` ; tout ce qui n'est pas une adresse `file://` avec
machine, ou un chemin local existant, part au vrai `xdg-open` inchangé (URL web, `obsidian://`...).

Pour `file://<machine>/chemin` :

- nettoyage : espaces de fin, suffixe `:ligne[:col]`, décodage `%xx` ;
- machine égale au nom du poste, ou vide : ouverture locale ;
- autre machine : le relais cherche à quel hôte de `~/.ssh/config` ce nom correspond. Les hôtes
  retenus suivent la règle de scpsend (premier nom de chaque `Host`, sans les jokers, les forges
  ni la liste `exclure`). La correspondance nom -> hôte est apprise à la première rencontre (un
  `ssh <hôte> hostname` par hôte, BatchMode, délai court), puis gardée dans
  `~/.cache/herdr-ouvrir/machines` ; un nom introuvable n'ouvre rien ;
- puis copie par `scp` (BatchMode, délai court) dans `~/.cache/herdr-ouvrir/<machine>/` en
  gardant l'arborescence, puis ouverture de la copie ;
- adresse coupée (fichier absent) : recherche sur la machine des fichiers dont le chemin commence
  par le texte reçu ; un seul résultat : il est ouvert ; zéro ou plusieurs : rien n'est ouvert ;
- ouverture : `xdg-open`, sauf un `.md` hors coffre Obsidian, voir « À établir » ;
- suffixe `:ligne` transmis à l'éditeur quand l'application par défaut est Sublime Text ;
- tout échec donne une notification de bureau d'une ligne et une ligne de journal avec sa raison.

### 3. La liste au clavier (toutes les machines)

Raccourci herdr `prefix+f`, type `popup` (`prefix+o` est pris par herdr), installé dans la config herdr de chaque machine. Il
tourne sur la machine du pane actif.

```
 Fichiers cités dans ce pane                      3 / 3
 > docs/specs/2026-12-22-ouvrir-design.md
   capture/ecran-accueil.png
   src/Controller/PanierController.php:42

 Entrée ouvrir   c copier le chemin   Échap fermer
```

- source : `herdr pane read <pane> --source recent-unwrapped` ; chemins et adresses `file://`
  extraits, résolus contre `HERDR_ACTIVE_PANE_CWD`, gardés seulement s'ils existent, sans doublon,
  le plus récemment cité en haut (herdr ne date pas les lignes : pas d'heure affichée) ;
- flèches ou saisie pour filtrer ; Entrée ouvre sur le poste ; `c` copie le chemin absolu dans le
  presse-papier du poste (OSC 52, comme `vue copier`) ; Échap ferme ;
- aucun fichier : une ligne le dit, la fenêtre se ferme seule.

Entrée, sur le poste : ouverture directe. Sur un serveur : le fichier doit arriver sur le poste,
voir « À établir ».

### Mise en place : comme scpsend (demande de l'utilisateur)

Rien à déclarer, rien à lancer à la main. `claude plugin install herdr-ouvrir@remia-tooling` sur
chaque machine ; à la session suivante le hook de démarrage lance `install.sh`, qui constate où il
tourne :

- partout : la consigne, et le raccourci `prefix+f` dans la config herdr (copie de la config
  gardée, diagnostic de `herdr server reload-config` vérifié, retour en arrière sur erreur) ;
- avec une session graphique (poste) : en plus, le relais `xdg-open` ;
- la liste des serveurs n'existe nulle part ailleurs que dans `~/.ssh/config` : un hôte ajouté est
  utilisable sans rien relancer, un hôte retiré ne l'est plus.

`install.sh --check` constate sans rien modifier, `--uninstall` retire tout, comme scpsend.

## À établir par essai pendant le développement

1. **Obsidian et un `.md` hors coffre.** Hypothèse : Obsidian n'ouvre que les fichiers de ses
   coffres. Décidé par l'utilisateur : le fichier est copié dans un sous-dossier dédié du coffre
   (`_herdr/`), mélangé au reste, et ouvert par `obsidian://open?path=` ; purge à 7 jours comme
   le cache. L'essai porte sur le mécanisme, plus sur le choix.
2. **Serveur vers poste depuis la liste.** Piste : la liste copie l'adresse `file://<machine>/...`
   dans le presse-papier du poste (OSC 52) et un raccourci du bureau lance le relais sur le
   contenu du presse-papier. À comparer avec un canal direct s'il en existe un simple.
3. **Rattrapage des adresses coupées** : coût et fiabilité de la recherche par début de chemin.
4. **Respect de la consigne** par Claude sur une vraie session de travail, et lisibilité.

## Choix du rédacteur (non discutés avec l'utilisateur, à corriger s'il le demande)

- **Interception du clic** : même mécanisme que `ctrlmajMDTerm`, un shim `xdg-open` placé avant
  le vrai dans le PATH du terminal graphique (prouvé, y compris ses pièges 1 et 10 du README de
  `ctrlmajMDTerm`). Migration : le nouveau shim remplace l'ancien ; `mdterm-open`, le scheme
  `mdterm://` et le fichier `remotes` sont retirés ; sur les serveurs `herdr-open-md` et `mdlink`
  aussi.
- **Hôtes de `~/.ssh/config` seulement** : le relais ne contacte jamais un hôte absent de cette
  liste. Un texte affiché ne peut donc pas faire partir un `ssh` vers un hôte arbitraire.
- **Garde-fous du relais** : taille maximale de copie 50 Mo ; le fichier est ouvert, jamais
  exécuté (la copie n'est jamais exécutable ; `.desktop` et `.AppImage` sont refusés) ; pas de liste de chemins
  interdits, l'utilisateur lit déjà ces fichiers par SSH et c'est lui qui clique.
- **Cache** : recopie à chaque ouverture (la copie affichée est toujours celle du moment du
  clic) ; purge des copies de plus de 7 jours à chaque appel.
- **Rattrapage des adresses coupées** : borné au dossier parent du texte reçu (une seule liste de
  dossier sur la machine, pas de `find`). Un seul fichier commence par le texte : ouvert. Sinon
  rien.
- **Chemin court ou relatif cliqué** (lignes Read/Edit, consigne oubliée) : sur le poste, tentative
  contre le dossier du pane actif du herdr local (`herdr pane current`) ; s'il n'existe pas là, le
  clic part au vrai `xdg-open` comme aujourd'hui. Pour ces cas, c'est la liste au clavier qui est
  la réponse.
- **Serveur sans le plugin** : ni consigne ni raccourci sur ce serveur, rien ne
  change par rapport à aujourd'hui. Pas de mode dégradé.
- **Serveur vers poste depuis la liste** (essai 2) : critère de choix, au plus un geste de plus
  après Entrée, sans démon permanent sur le poste. Repli si rien ne tient ce critère : la liste
  affiche l'adresse `file://<machine>/...` raccourcie sur une ligne, prête pour le Ctrl+Maj+clic.
- **Plateforme** : poste Linux avec `xdg-open` et `notify-send` ; serveurs Linux. Rien pour macOS.
- **Tests** : `selftest.sh` avec de faux `ssh`, `scp`, `xdg-open` et `herdr` en tête de PATH ;
  aucun accès réseau. Journal du relais : `~/.cache/herdr-ouvrir/relais.log`.

## Laissé au réalisateur

Langage et découpage des scripts (le dépôt est en bash, avec un `selftest.sh` par plugin) ; outil
de sélection de la liste ; durée de vie et purge du cache ; forme exacte du texte de la consigne.
