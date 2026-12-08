# La voix de l'utilisateur : procédure pour l'agent

Le skill s'installe et se met à jour comme plugin (`/plugin`, marketplace `remia-tooling`) : il n'y a
rien à copier. Ce fichier ne décrit que la **voix**, qui règle la façon d'écrire au nom de
l'utilisateur. Elle est propre à chaque machine et ne vit pas dans le plugin :

| Fichier | Contenu |
|---|---|
| `~/.config/remia-tooling/anti-slop-fr/VOICE.md` | la voix : registre, façon de construire une explication, expressions, interdits, extraits |
| `~/.config/remia-tooling/anti-slop-fr/liste-noire-perso.md` | les formules que cet auteur n'emploie jamais, et les mots de la liste générale qu'il emploie quand même |
| `~/.config/remia-tooling/anti-slop-fr/transformations-perso.md` | des avant/après dont l'« après » est une vraie phrase de l'auteur |
| `~/.config/remia-tooling/anti-slop-fr/<destinataire>.md` | une fiche par correspondant régulier : registre relevé, ouverture, clôture, sujets |

Une mise à jour du plugin ne touche à aucun de ces fichiers. Le skill lit tous les `.md` du dossier
(étape 0 de `SKILL.md`).

## 1. Forme de `VOICE.md`

```markdown
# Ma voix : <nom>

> D'où vient ce fichier : combien de textes, de quelles années, à quelle date.

## Qui je suis (en une phrase)
## Mon registre
   Pronom, ton dominant, humour, franchise.
## Comment je construis une explication
## Ce qui fait qu'on sent que c'est moi
## Mes expressions signature
## Ce que je ne dis jamais
## Mes sujets de prédilection
## Ma structure préférée
## Exemples de ma voix
   Extraits de vrais textes, datés, avec le contexte en titre.
## Selon le support
   Mail, message, doc de projet, texte public, rapport : ce qui change.
   Puis le tableau « Registre selon le destinataire » : tu ou vous, ouverture, clôture.
## Historique des enrichissements
   Une ligne datée par ajout.
```

## 2. Construire la voix (lecture seule)

La voix se déduit de textes que l'utilisateur a écrits lui-même. Elle ne s'invente pas et ne se
remplit pas à partir d'un questionnaire.

**1. Réunir le corpus.** Les textes envoyés par l'utilisateur, dans les sources qu'il ouvre :
messagerie (dossier des messages envoyés), messages de chat, documents, posts. Chercher par
correspondant et par période pour couvrir plusieurs registres et plusieurs années. Écarter :

- les passages cités et les signatures ;
- les textes rédigés par une IA ;
- les textes dans une autre langue ;
- tout ce que l'utilisateur demande de laisser de côté.

Noter la taille du corpus (messages, mots, années) et ses limites : une période qui pèse peu donne
des chiffres indicatifs, pas probants.

**2. Compter.** Fréquences pour 1 000 mots, par période si le corpus couvre plusieurs années, et à
part pour le tutoiement et le vouvoiement, qui ne s'écrivent pas pareil.

**3. Lire en entier** les textes les plus longs de chaque période, une trentaine. Les réponses
courtes donnent les tics, les longues donnent la construction.

**4. Passer le corpus dans cette grille.**

| Ce qu'on regarde | Ce qu'on relève | Référence |
|---|---|---|
| Niveau graphique | ponctuation, points de suspension, smileys, majuscules, accents, fautes récurrentes | graphématique |
| Oralité écrite | « bon », « bah », « du coup », « bref » : fréquence et place | marqueurs discursifs |
| Atténuation et amplification | « peut-être », « a priori », « un peu » face à « vraiment », « surtout », majuscules | Hyland, métadiscours |
| Implication | taux de « je » et de « tu », questions, verbes d'opinion (« je pense ») | Biber, analyse multidimensionnelle |
| Critique et ménagement | comment une critique dure est amenée, puis désamorcée (humour, auto-dérision) | Brown et Levinson, politesse |
| Construction d'un conseil | fait, raison, conclusion, réserve (« sauf si ») | Toulmin, argumentation |
| Ce que fait chaque message | ordre, conseil, promesse, aveu de limite | actes de langage |
| Ouvertures et fermetures | formule d'attaque, mot de la fin, signature, post-scriptum | |

**5. Comparer les périodes**, si le corpus couvre plusieurs années. Séparer ce qui est stable de ce
qui a changé. Chaque différence se termine par un choix à faire par l'utilisateur : garder le trait
récent, réintroduire l'ancien, ou l'abandonner. Écrire cette comparaison dans un rapport à part,
sans toucher à `VOICE.md`.

**6. Choisir les extraits.** De vrais textes, datés, un par registre. Jamais d'exemple inventé :
quand un doute surgit sur le ton, ce sont les extraits qu'on relit, avant les règles.

Ne rien inventer : une section sans indice reste vide et le dit.

## 3. Proposer, puis écrire seulement avec accord

Montrer à l'utilisateur le fichier rempli, avec pour chaque trait **le texte qui le justifie** (date,
destinataire, phrase). Lui demander : valider tel quel, corriger, ou laisser vide. Trancher avec lui
les choix de la comparaison entre périodes. Puis écrire dans `~/.config/remia-tooling/anti-slop-fr/`,
et rien ailleurs.

## 4. Enrichir (toujours avec accord)

- L'utilisateur corrige une tournure : proposer de l'ajouter à « Ce que je ne dis jamais » ou à
  `liste-noire-perso.md`.
- Il valide un texte écrit en son nom : proposer de le garder comme extrait.
- Il écrit souvent à la même personne : proposer une fiche à son nom.
- Chaque ajout prend une ligne datée dans « Historique des enrichissements ».

## 5. Confidentialité

Ces fichiers décrivent une personne et citent ses correspondants : ils restent sur la machine de
l'utilisateur. Ne jamais les commiter dans ce dépôt, ni y recopier un nom, une adresse, un numéro ou
un extrait de message.

## 6. Vérifier

Session suivante : le skill apparaît dans la liste. Faire rédiger un court message au nom de
l'utilisateur, puis le comparer à un extrait de `VOICE.md` adressé au même genre de destinataire.
