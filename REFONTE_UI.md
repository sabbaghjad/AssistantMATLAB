# Refonte de l’interface native MATLAB

La refonte utilise `uifigure`, `uigridlayout`, `uitabgroup` et `uiaxes`. Le code de résolution et les catalogues de propriétés conservent leur rôle. La branche de travail est `codex/refonte-ui-ux` et le point de comparaison est `ed0f048`.

## Utilisation

- Le panneau **Configuration** contient la notion, l’opération, l’expression, les options de tracé et l’aide-mémoire. Le champ principal reçoit l’expression seule. Les champs contextuels reçoivent les options. Le [catalogue historique](Catalogue_Saisie.md) reste disponible pour les anciennes saisies et substitutions. L’aide peut être masquée ou rouverte indépendamment du panneau, et reprend la totalité du texte correspondant à l’opération.
- **Résoudre** calcule et affiche la réponse, la démarche ou le graphique approprié. Le bouton **Copier** reprend la même expression réutilisable et conserve la sélection d’une région quand le résultat a plusieurs branches.
- **Replier la saisie** dans la barre du haut libère la largeur. **Afficher la saisie** restaure le panneau avec son contenu. À faible largeur, les marges diminuent et le contexte redondant en tête disparaît. La démarche, les réponses longues et le panneau de configuration peuvent défiler.
- Les onglets de tracé conservent leurs noms par domaine, les sélecteurs de branche et de composante ainsi que les cartes et les schémas. Les axes de spectre restent différés tant que le parcours ne les réclame pas.

## Présentation et ressources

La palette commune est définie dans `src/paletteAssistant.m`. `src/styleAxes.m` harmonise le contraste, les graduations et l’ordre des couleurs. Les styles des étapes et le repli du panneau sont dans `src/Version2.m`. Les fonctions de tracé conservent les calculs de leurs vecteurs, limites et régions. L’interface prend en charge les polices Windows Segoe UI et Consolas et le rendu LaTeX intégré à MATLAB. La palette claire est le seul thème proposé. Les onglets et listes déroulantes conservent leurs conventions natives de sélection, de clavier et de focus.

## Validation hors ligne sur le portable

1. Vérifier que MATLAB R2026a et les toolboxes Symbolic Math et Signal Processing se lancent avec la licence disponible hors ligne.
2. Fermer MATLAB. Désactiver le Wi-Fi et débrancher Ethernet ou toute autre liaison active. Relancer MATLAB depuis une session neuve.
3. Dans le dossier du projet, lancer `AssistantMATLAB`. Résoudre une Fourier directe, une Laplace inverse et une Z inverse. Par exemple, utiliser `exp(-2*t)*u(t)`, `3*s/(s^2-s-2)` et `1/((1-q/2)*(1-2*q))`.
4. Ouvrir chaque démarche et le graphique disponible. En Z, changer de branche, copier une réponse et la coller dans le champ. Consulter l’aide-mémoire et replier puis rouvrir la saisie.
5. Pour couvrir les autres opérations, lancer la suite depuis la racine, pendant que le réseau reste coupé.

~~~matlab
r = runtests({'tests/TestAssistantMATLAB.m','tests/TestPerformanceAssistantMATLAB.m'});
assertSuccess(r)
~~~

## Reproduire les captures et les mesures

Dans deux sessions MATLAB neuves, ouvrir successivement une copie stable et la version de travail. Ajouter au chemin MATLAB le répertoire `tests` de la refonte, puis appeler `auditRefonteUI(destination)` depuis la racine à mesurer. Choisir un répertoire de sortie distinct pour chaque version. Les captures PNG et `mesures.csv` sont produits localement. L’option `auditRefonteUI(destination,false)` mesure sans captures. La mesure distingue première ouverture, médiane de cinq ouvertures chaudes et médianes de sept résolutions après préchauffage. Les durées incluent `drawnow`.

Depuis le projet, `verifierRenduPhase3(reference,pwd,destinationCSV)` compare le contenu des réponses et des démarches et les données graphiques. La comparaison autorise les changements de style. `verifierErgonomieUI(destination)` vérifie également le repli et l’égalité du texte de l’aide pour chaque opération. Il exporte les vues à 860 × 590 et 1 500 × 820 pixels et celle de l’éditeur de signal.

## Résultats de validation

Sous MATLAB R2026a Update 5, les 15 tests MATLAB Unit Testing réussissent. Les dix comparaisons avant/après donnent la même réponse, les mêmes lignes de démarche dans le même ordre et les mêmes données de tracé. Le contrôle d’ergonomie vérifie le repli et la restitution de la saisie, la lisibilité de l’aide en fenêtre compacte et le texte de l’aide pour toutes les opérations. Les fichiers du moteur mathématique et les catalogues correspondent à la version stable.

La vérification des sources n’a trouvé aucun appel réseau ni URL d’exécution. Un essai avec les adaptateurs réseau effectivement coupés reste à réaliser selon le protocole ci-dessus.

## Impact sur les performances

Mesures sur le poste de bureau Ryzen 7 5700X3D sous R2026a Update 5. La référence est la moyenne des deux sessions stables qui encadrent la session du candidat final. Les mises au point intermédiaires de la refonte sont exclues du tableau. Chaque session utilise les mêmes entrées et options de tracé.

| Scénario | Stable (ms) | Refonte (ms) | Variation du temps |
|---|---:|---:|---:|
| Ouverture froide | 5114 | 5238 | +2,4 % |
| Ouverture chaude | 1434 | 1468 | +2,4 % |
| Fourier directe | 172 | 165 | -3,8 % |
| Fourier avec tracé | 142 | 154 | +8,5 % |
| Laplace inverse | 884 | 923 | +4,4 % |
| Z inverse | 607 | 613 | +0,9 % |

Les écarts de résolution vont de quelques millisecondes à 39 ms. Le scénario fenêtres Fourier avec tracé présente la plus forte hausse relative, environ 12 ms. Le test ciblé couvre quatre résolutions. La variabilité entre sessions reste observable, notamment pour les résolutions Fourier directe et Z. Les résultats bruts sont dans les dossiers locaux `output/refonte-ui/avant`, `avant2` et `apres`. Les captures sont disponibles aux mêmes emplacements.


## Saisie structurée

Panneau contextuel sous l’expression, paramètres avancés repliables, bouton de répartition et exemple complet. Les champs facultatifs sont vides. La composition se fait au clic Résoudre. Validation MATLAB en attente.
