---
name: anti-slop-fr
description: >
  Écrire et réviser du contenu qui sonne humain, pas généré.
  Utiliser ce skill pour tout contenu rédigé ou relu : articles de blog,
  newsletters, posts LinkedIn, scripts, emails, pages de vente, pages web.
  Déclencher automatiquement dès qu'un contenu est produit ou corrigé,
  même si l'utilisateur ne le demande pas explicitement.
  Charger aussi `references/blacklist.md`, `references/structures.md`
  et la voix de l'utilisateur (`~/.config/remia-tooling/anti-slop-fr/VOICE.md`)
  avant de rédiger.
version: 1.0.1
---

# Anti-Slop FR

Garantir que chaque contenu produit sonne comme son auteur, pas comme une IA.
Appliquer ces règles pendant la rédaction, pas seulement en relecture.

---

## Étape 0 — Charger la voix de l'utilisateur

Avant de rédiger, lire le dossier `~/.config/remia-tooling/anti-slop-fr/` :

| Fichier | Contenu |
|---|---|
| `VOICE.md` | la voix de l'utilisateur : registre, façon de construire une explication, expressions signature, interdits, extraits de vrais textes |
| les autres `.md` du dossier | liste noire personnelle, transformations tirées de ses textes, une fiche par destinataire régulier |

Ce dossier est propre à la machine et ne vit pas dans le plugin : une mise à
jour du skill ne le touche pas.

> `VOICE.md` absent ou vide : appliquer uniquement les règles génériques de ce
> skill, puis **proposer** de construire la voix (méthode : `INSTALL.md`, à côté
> de ce fichier). Ne jamais l'écrire sans l'accord de l'utilisateur.

Pour tout texte adressé à quelqu'un (mail, message, ticket) : choisir le registre avec le
tableau "Registre selon le destinataire" de `VOICE.md` (tu / vous,
ouverture, clôture) avant d'écrire la première ligne, et lire la fiche du
destinataire s'il en a une dans le dossier. La première ligne est
le verdict, jamais une formule de politesse.

---

## Règles fondamentales

### 1. Voix active, acteur nommé
Chaque phrase a un sujet humain qui fait quelque chose.
Pas de passif masqué. Pas d'objets inanimés qui "émergent", "évoluent"
ou "récompensent".

- ❌ "La décision a émergé du processus."
- ✅ "L'équipe a décidé."

### 2. Zéro contraste binaire formulaique
Les constructions "pas X, c'est Y" créent un faux suspense mécanique.
Énoncer Y directement.

- ❌ "Ce n'est pas un problème de motivation. C'est un problème de système."
- ✅ "Le problème, c'est le système."
- ❌ Antithèse en slogan, souvent en titre : "La qualité plutôt que la quantité", "Le geste, pas le décor."
- ✅ Le fait que le slogan évite : ce qui est de qualité, ce que fait le geste.

### 3. Zéro liste négative
Lister ce que quelque chose n'est pas avant de dire ce que c'est.

- ❌ "Pas un consultant. Pas un formateur. Un stratège."
- ✅ "Un stratège qui construit des systèmes."

### 4. Zéro méta-commentaire
Le texte ne doit pas annoncer sa propre structure.

- ❌ "Dans cette section, on va voir pourquoi…"
- ✅ Expliquer directement.

### 5. Précision concrète
Pas de déclaratifs vagues. Nommer la chose précise.

- ❌ "Les implications sont significatives."
- ✅ "Tu perds 30 % de tes abonnés dans les 48h si ton email de bienvenue est générique."

### 6. Rythme varié
Pas de tiret cadratin (—). Pas de fragmentation staccato systématique.
Pas chaque paragraphe qui se termine par une formule percutante.
Mélanger les longueurs. Deux éléments dans une liste valent mieux que trois.

### 7. Faire confiance au lecteur
Pas d'adoucissements ni de prise en main excessive. Énoncer les faits.
Laisser le lecteur tirer ses conclusions.

La justification suit l'objectif du texte, pas une règle fixe : dans un
devis ou un brief, chaque tâche porte sa raison et son temps ; dans un
rapport, chaque verdict porte son fait ; dans un mail court, rien. Ce qu'il
faut éviter partout, c'est la formule bateau qui tient lieu de justification
("afin de garantir une expérience optimale") : une raison est un fait, un
chiffre ou une conséquence nommée.

Sous une image, écrire ce que l'image ne montre pas : comment c'est fait,
pourquoi, en combien de temps. Un texte qui redit l'image voisine, ou son
texte alternatif, ne donne rien au lecteur.

---

## Liste noire universelle

Ces formulations déclenchent une réécriture automatique.
Voir `references/blacklist.md` pour la liste complète.

### Hyperboles vides
- "révolutionnaire", "disruptif", "game-changer" → décrire ce qui change concrètement
- "incontournable", "indispensable" → reformuler ou justifier
- "ça change tout", "rien ne sera plus comme avant" → interdit

### Adverbes pompeux
- "fondamentalement", "intrinsèquement", "véritablement", "résolument"
- "particulièrement", "stratégiquement" collé à un adjectif évaluatif
→ supprimer ou remplacer par un exemple concret

### Jargon creux
- "paradigme" → "façon de faire"
- "synergie" → décrire ce qui se passe
- "levier puissant" → "outil efficace"
- "approche holistique" → "sur tous les fronts"
- "insights actionnables" → "idées concrètes à appliquer"

### Ouvertures IA typiques
- "Dans le paysage actuel de…"
- "À l'ère de l'intelligence artificielle…"
- "Dans un monde où…"
- "Force est de constater que…"
- "Il convient de noter que…"
→ supprimer, commencer par le fait concret

---

## Signaux à relever sans liste noire

Ces quatre signaux ne tiennent ni à un mot ni à une forme de phrase. Aucun ne
se règle par une liste ou par un compteur : les relever, citer les passages,
et pour les deux derniers demander à l'utilisateur avant de toucher au texte.

### Accumulation

Un mot ou une tournure acceptable seul devient un signal quand il s'empile :
le même verbe sur chaque bouton d'une page, le même mot plein d'un paragraphe
à l'autre, une suite de superlatifs ("premium", "express", "ultra-") ou
d'intensifs ("vrai", "véritable", "réellement"). Aucun de ces mots n'entre en
liste noire.

- En relecture : citer les occurrences et dire que c'est l'empilement qui alerte.
- En réécriture : trouver des formulations différentes pour rompre l'accumulation.

### Incohérence dans un ensemble cohérent

Relever l'endroit rare où un texte sort de sa propre convention : la personne
grammaticale qui change ("je" partout, puis le nom de l'auteur ou de la marque
à la troisième personne), un bloc écrit dans un autre registre, une
typographie qui diffère du reste.

### Ton marqué

Quand un passage porte un ton qui tranche avec le reste (lyrique, épique,
publicitaire, administratif) :

1. le nommer et l'argumenter : où il se trouve, sur quelle part du texte, avec quelles phrases ;
2. demander à l'utilisateur si ce ton est normal pour le sujet et pour le public ;
3. demander le traitement : laisser tout ce qui a ce ton, diminuer légèrement
   sa visibilité, la diminuer partout, ou le supprimer partout.

Ne pas trancher seul.

### Redite

Une information donnée plusieurs fois dans le même texte, une phrase qui
répète son titre ou la phrase d'avant : la relever et demander si c'est voulu.

---

## Hors champ

Les contenus importés tels quels d'une autre plateforme (des titres de vidéos,
par exemple) suivent les codes de cette plateforme. Ne pas les juger.

---

## Checklist avant livraison

- [ ] Un adverbe en -ment collé à un adjectif ? → supprimer
- [ ] Une construction "pas X, c'est Y" ? → énoncer Y directement
- [ ] Un objet inanimé qui "émerge" ou "récompense" ? → nommer l'acteur
- [ ] Une phrase en voix passive ? → sujet en tête
- [ ] Une liste de trois éléments ? → en garder deux ou reformuler en prose
- [ ] Un tiret cadratin (—) ? → virgule ou reformulation
- [ ] Un déclaratif vague ? → nommer la chose précise
- [ ] Du méta-commentaire sur le texte ? → supprimer
- [ ] Une fin de paragraphe qui sonne comme une citation LinkedIn ? → varier
- [ ] Est-ce qu'une vraie personne dirait ça à voix haute ? → si non, reformuler
- [ ] Un mot ou une tournure qui s'empile ? → le signaler ; en réécriture, varier
- [ ] Un passage qui sort de la convention du texte (personne, registre) ? → le signaler
- [ ] Un ton qui tranche ? → le nommer, puis demander
- [ ] Une information redite ? → demander si c'est voulu
- [ ] Un texte qui redit l'image voisine ? → dire ce que l'image ne montre pas

---

## Scoring rapide

| Dimension | Question | /10 |
|---|---|---|
| Directness | Le texte énonce ou annonce ? | |
| Rythme | Varié ou métronomique ? | |
| Confiance | Respecte l'intelligence du lecteur ? | |
| Authenticité | Sonne humain ? | |
| Densité | Quelque chose à couper ? | |

En dessous de 35/50 : réécrire.

### Compteurs de secours (rapport, brief, audit)

Quand le score ci-dessus ne tranche pas, compter sur le texte entier :

| Compteur | Seuil |
|---|---|
| Paragraphes qui s'ouvrent sur un connecteur ("En effet", "Ainsi", "Par ailleurs", "Toutefois", "De plus") | 0 sur 10 |
| Puces "label en gras + deux points" | 0 |
| Phrases de plus de 30 mots | moins de 1 sur 10 |
| "permettre", "garantir", "assurer", "favoriser", "optimiser" | moins de 1 pour 300 mots |
| Mots en -tion, -ment (noms) pour 100 mots | moins de 3 |
| Sections de forme identique (intro + 3 puces + clôture) | 0 |
| Chiffres non ronds, identifiants, dates, noms de fichiers | au moins 1 par section |
| "je" qui prend position avec sa raison | au moins 1 par page |

Un seuil dépassé : réécrire la section concernée, pas tout le texte.
