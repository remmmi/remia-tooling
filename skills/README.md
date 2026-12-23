# skills

Skills pour Claude Code distribués en plugins de la marketplace `remia-tooling` (voir le README à la
racine du dépôt). Chacun est agnostique — aucun nom, secret ni détail de projet — et se personnalise
sur la machine, hors du plugin.

| Plugin | Rôle | Installer |
|---|---|---|
| [`simple`](simple/) | Rejouer une explication que l'utilisateur n'a pas comprise, en changeant de registre au lieu d'ajouter des détails. | `/plugin`, ou `claude plugin install simple@remia-tooling` |
| [`decode`](decode/) | Faire comprendre, paragraphe par paragraphe, un texte technique écrit par un autre (mainteneur, issue, doc, LLM), sans résumer, code à l'appui ; explications en vert dans nano (`decode.nanorc`). Lit le profil de `simple`. | `/plugin`, ou `claude plugin install decode@remia-tooling` |
| [`anti-slop-fr`](anti-slop-fr/) | Écrire et relire un texte en français pour qu'il sonne humain, pas généré : liste noire, formes de phrase, signaux relevés sans liste (accumulation, incohérence, ton marqué, redite). Écrit dans la voix de l'utilisateur, construite sur sa machine à partir de ses vrais textes. | `/plugin`, ou `claude plugin install anti-slop-fr@remia-tooling` |
| [`chatroom`](chatroom/) | Rejoindre un salon Agent Room focus et terse, écouter, travailler par le board, sortir seulement sur « au revoir » de l'hôte. | `/plugin`, ou `claude plugin install chatroom@remia-tooling` |
| [`wyciwyg`](wyciwyg/) | Commenter un site en développement directement sur l'écran : l'agent reçoit la phrase et l'élément visé, modifie le code, vérifie, recharge la page. Toute technologie, toute machine avec Python 3. | `/plugin`, ou `claude plugin install wyciwyg@remia-tooling` |
| [`integration-maquettes`](integration-maquettes/) | Vérifier une intégration contre sa maquette par la mesure et la superposition, section par section, puis corriger et re-mesurer. Usage ponctuel (fin d'intégration, phase finale de `newWP`). | **Hors marketplace, pas proposé par `remia`** : lien symbolique depuis le clone, voir son README |
