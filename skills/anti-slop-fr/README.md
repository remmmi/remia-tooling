# anti-slop-fr : écrire un texte qui sonne humain

Un texte généré se reconnaît à ses formules (« dans un monde où », « levier puissant ») et plus
encore à ses formes : le contraste « pas X, c'est Y », l'énumération par trois, l'objet inanimé qui
agit à la place d'une personne. Ce skill fait travailler l'agent sur les deux, pendant la rédaction
et à la relecture, et lui fait écrire dans la voix de l'utilisateur quand elle est renseignée.

Adapté du skill « Anti-Slop FR » de Stéphane Truphème (captainmarketing.io), sous licence MIT : voir
`LICENSE`.

## Installer

Plugin `anti-slop-fr` de la marketplace `remia-tooling` : `/plugin` dans Claude Code, ou
`claude plugin install anti-slop-fr@remia-tooling`. Le skill propose de construire la voix à son
premier usage.

## Fichiers

| Fichier | Rôle |
|---|---|
| `.claude-plugin/plugin.json` | le plugin (nom, version) |
| `SKILL.md` | le skill : règles, signaux à relever, checklist, score |
| `references/blacklist.md` | formules à réécrire, par famille |
| `references/structures.md` | formes de phrase et de document à éviter |
| `examples/transformations.md` | avant/après |
| `INSTALL.md` | procédure pour l'agent qui construit la voix : déduite des textes de l'utilisateur, proposée, écrite seulement avec accord |
| `LICENSE` | licence MIT du skill d'origine |

## Ce qui reste sur la machine

Dossier `~/.config/remia-tooling/anti-slop-fr/`, lu en entier par le skill avant de rédiger :

- `VOICE.md` : la voix de l'utilisateur, avec des extraits de ses vrais textes ;
- `liste-noire-perso.md` : ses interdits à lui, et les mots de la liste générale qu'il garde ;
- `transformations-perso.md` : des avant/après tirés de ses textes ;
- une fiche par destinataire régulier.

Ces fichiers décrivent une personne et ses correspondants. Ils restent hors du plugin : une mise à
jour ne les touche pas, et rien n'en part vers le dépôt.

## Ce que le skill relève sans liste noire

- L'accumulation : un mot acceptable seul qui s'empile dans une page.
- L'incohérence : l'endroit rare où un texte sort de sa propre convention.
- Le ton marqué : le skill le nomme, l'argumente et demande quoi en faire.
- La redite : le skill demande si elle est voulue.

## Versions

`version` de `.claude-plugin/plugin.json` et `version:` du frontmatter de `SKILL.md`, montées ensemble
(`tests/check.sh` le vérifie) ; mineure = retouche de formulation ou de règle, majeure = changement de
comportement visible.

| Version | Changements |
|---|---|
| 1.0.1 | Deux exemples d'antithèse en slogan remplacés par des exemples inventés : aucun exemple du skill ne reprend la phrase d'un site réel. |
| 1.0.0 | Plugin de la marketplace `remia-tooling`. La voix, la liste noire personnelle et les fiches par destinataire sortent du skill : `~/.config/remia-tooling/anti-slop-fr/`. Méthode pour construire la voix (`INSTALL.md`). Signaux relevés sans liste noire (accumulation, incohérence, ton marqué, redite), tics de page web, texte qui redit l'image voisine, contenus importés hors champ. |
