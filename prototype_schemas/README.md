# Prototype de schémas fonctionnels

Depuis la racine d’AssistantMATLAB, exécuter dans MATLAB R2026a :

```matlab
addpath('prototype_schemas');
fig = PrototypeSchemas;
```

1. À l’ouverture, l’exemple Laplace montre une chaîne directe `1/(s+1)` et un gain de retour `-1/2` relié à un sommateur à entrées positives.
2. Glisser un **Gain** depuis la palette. Tirer un fil du port plein vers un port creux. Un port de sortie peut alimenter plusieurs fils. Pour poser un point de branchement au milieu d’un fil, double-cliquer sur le fil, puis tirer un nouveau fil depuis la jonction.
3. Au dépôt d’un **Gain** ou d’une **Fonction de transfert**, le champ **Expression** est prêt à recevoir la nouvelle valeur. Double-cliquer sur un bloc existant pour sélectionner son expression. Saisir par exemple `-K/2` ou `K/(s+3)^2`, puis appuyer sur Entrée ou **Appliquer**. Les fractions et puissances sont mises en forme sur le bloc. Les autres blocs ont une valeur fixe. Un sommateur sélectionné permet d’ajouter une entrée positive. Pour soustraire un signal, placer un gain négatif sur sa branche.
4. Sélectionner un bloc et choisir **Gauche**, **Droite**, **Haut** ou **Bas** dans **Côté des ports**. Pour une branche de retour qui va vers la gauche, cliquer sur **Inverser les ports** sur le gain, puis placer l’entrée de retour du sommateur en **Bas**. Le port plein reste une sortie et le port creux reste une entrée. Les fils restent raccordés.
5. **Démêler les fils** recalcule les trajets orthogonaux autour des blocs sans les déplacer. Le résultat est annulable. La grille aligne automatiquement les blocs. Utiliser la molette ou `+` / `−` pour zoomer, le bouton droit de la souris pour déplacer la vue et **Ajuster** pour cadrer le schéma. `Suppr`, `Ctrl+D`, `Ctrl+Z` et `Ctrl+Y` agissent lorsque le canevas a le focus. **Nouveau** ouvre un canevas vide.
6. Sélectionner **Transformée en Z** pour essayer le retard `z^(-1)`. Le retour au domaine Laplace recharge le schéma Laplace de la session.
7. Cliquer sur **Envoyer à MATLAB**. La fenêtre confirme le nombre de blocs et de fils reçus. MATLAB affiche le JSON et le conserve avec sa version décodée. Le champ `side` indique le côté graphique de chaque port.

Si le curseur quitte **Expression**, sélectionner le bloc et appuyer sur **F2** pour reprendre la saisie. Le message **Expression appliquée au bloc** confirme la validation.

```matlab
fig.UserData.schema
fig.UserData.schemaJson
fig.UserData.diagnostic
```

Le canevas et l’historique restent dans la page `uihtml`. Seuls un diagnostic au démarrage, le schéma demandé et son accusé de réception franchissent le pont. Les données sont conservées en mémoire jusqu’à la fermeture de la fenêtre. Les expressions sont transmises telles quelles. L’affichage utilise MathML et reprend le texte lorsque la notation sort de la syntaxe reconnue. Le lancement autonome exporte le schéma. Pour le résoudre, passer par Laplace ou Z → Schéma fonctionnel dans AssistantMATLAB. Les dessins intégrés restent en mémoire dans la session de l’application. Les sommes acceptent deux à six entrées, et un port d’entrée reçoit un seul fil. Sur un schéma dense, des croisements peuvent subsister. Espacer les blocs puis relancer le routage au besoin.

## Ressources locales

`web/vendor/` contient le bundle maxGraph 0.25.2, ses images et sa licence Apache-2.0. Les fichiers fournis s’ouvrent directement depuis MATLAB. En développement, `npm install` puis `npm run build` dans `prototype_schemas/` permettent de régénérer le bundle à partir de `maxgraph-entry.mjs`. Node.js intervient à la compilation seulement.
