# Feuille de route d’AssistantMATLAB

## Feuille de route actuelle

Le périmètre de l’examen porte sur le traitement des signaux et les systèmes LTI. Les circuits électriques sont exclus. Les sections historiques ci-dessous conservent le contexte du projet.

| Tranche | Portée et condition de validation |
| --- | --- |
| 1 · Réponse fréquentielle et énergie en bande | Validée par l’utilisateur. Réponse fréquentielle Fourier, Z et Laplace, énergie en bande et conception du coupe-bande FIR. Le TP5 5.25 f reste à automatiser avec l’option d’égalisation proposée. La cascade saisie manuellement est déjà vérifiable. |
| 2 · Éditeur graphique de schémas fonctionnels | Validée le 10 décembre 2026. Éditeur Laplace et Z, réduction guidée, rétroactions, retour unitaire, équation différentielle et stabilité paramétrique en Laplace. |
| 3 · Relations et équations des systèmes | Suspendue. Les compléments Z déjà livrés restent disponibles. |
| 4 · Paramètres de systèmes | Suspendue. La stabilité paramétrique du parcours Schéma fonctionnel fait partie de la tranche 2. |
| 5 · Compléments des TP | Suspendue. |

La prochaine feuille de route reste à définir. Elle sera recentrée sur l’ergonomie, la couverture des exercices de révision et la préparation finale du projet.

### Validation de la tranche 1

Sur le bureau, sous R2026a Update 5, 16 tests MATLAB ont réussi et les dix parcours comparés à l’instantané `732074d` donnent les mêmes réponses, démarches et données de tracé. L’essai ciblé final vérifie aussi l’encoche à 60 Hz et l’égalisation du gain aux extrémités du TP5 5.25.

La validation de publication a rejoué ces 16 tests et comparé de nouveau les dix parcours après les ajouts aux équations aux différences. Le contrôle des sources exécutées ne relève aucun appel à un service distant. L’essai de démarrage avec les adaptateurs réseau coupés reste à faire selon [le protocole hors ligne](REFONTE_UI.md#validation-hors-ligne-sur-le-portable).

Le banc de publication est conservé dans `output/publication-candidat`. Après les écarts observés sur un premier passage, le contre-essai en sessions indépendantes donne, de la référence à la version publiée, 305 → 310 ms pour Fourier inverse avec tracé, 577 → 586 ms pour Z inverse avec tracé et 278 → 286 ms pour la navigation. Ce sont les médianes de neuf répétitions après trois préchauffages sur le bureau.

Les mesures du banc général sont conservées dans `output/tranche1-reference` et `output/tranche1-candidat`. Le premier passage a montré une hausse sur l’inverse Fourier avec tracé (308 → 351 ms) et l’aller-retour Fourier–Z (237 → 260 ms). Un nouveau passage ciblé, candidat puis référence, donne respectivement 303 → 276 ms et 265 → 271 ms, sur neuf répétitions par version. Les hausses du premier passage ne se reproduisent pas à la même ampleur. L’essai sur le portable reste à effectuer.

## Faisabilité de l’éditeur graphique

### Bibliothèques

Les tailles d’archive correspondent aux distributions npm des versions étudiées. Ces archives incluent les fichiers de développement distribués par chaque paquet. Le poids embarqué dépend de la compilation navigateur et de ses ressources locales.

| Solution | Licence et poids mesuré | Apport et travail restant |
| --- | --- | --- |
| **maxGraph 0.25.2** | Apache-2.0. Archive 1,045 Mo. Diagnostic compilé d’environ 410 ko de JavaScript minifié, 113 ko après gzip. | Palette via `makeDraggable`, sélection, édition de cellules, zoom, accrochage, routage orthogonal et Manhattan, historique transactionnel natif. Ajouter les formes du cours, les règles des ports, le panneau des valeurs, la duplication et les branchements sur un fil. |
| **React Flow 13.0.3** | MIT. Archive 333 ko, plus React, React DOM et les dépendances transitives. Poids final du bundle à mesurer. | Nœuds et ports personnalisés, sélection, zoom, grille et arêtes en escalier. Palette externe via Pointer Events. Ajouter l’historique, la duplication et le routage évitant les blocs. |
| **Drawflow 0.0.60** | MIT. Archive 15,5 ko, avec environ 48 ko de JavaScript et CSS minifiés utilisables directement. | Glissement des nœuds, ports multiples, zoom et sauvegarde. Les fils sont courbes et les points de passage s’éditent manuellement. L’orthogonalité, l’historique et l’ergonomie de sélection demandent davantage de développement. |
| **JointJS 4.3.5** | MPL-2.0 pour le cœur. Archive 1,482 Mo. JointJS+ est une extension commerciale. | Ports et routage Manhattan. Prévoir le travail de palette et d’historique avec le cœur libre ou évaluer la licence de l’extension. |
| **MATLAB natif / Simulink** | MATLAB natif utilise le runtime déjà présent. L’éditeur Simulink exige le produit et sa licence. | Les primitives natives peuvent dessiner un schéma. Les ports, les gestes, l’historique et le routage demanderaient un éditeur sur mesure. Simulink fournit les gestes et la bibliothèque de blocs dans son propre éditeur. |

**Candidat recommandé — maxGraph.** Le diagnostic dans MATLAB R2026a Update 5, sur le bureau, a chargé une distribution locale compilée et confirmé un aller-retour JavaScript–MATLAB dans Chromium 141. De vrais gestes de souris ont validé le dépôt depuis une palette, la capture du pointeur et une connexion de retour entre deux blocs. Le premier lien, orthogonal, a aussi passé un essai d’annulation et de rétablissement par l’API. Le glisser-déposer HTML natif a également produit un événement de dépôt. Pour l’éditeur, employer les gestes maxGraph dans la même page et désactiver la sélection de texte sur le canevas, en la conservant dans le panneau de propriétés. Le test réseau coupé sur les deux postes, le branchement sur un fil et la prise en main de l’éditeur complet restent à valider.

### Intégration et validation de la tranche 2

Sous MATLAB R2026a, la résolution a été vérifiée sur sept schémas des TP5 et TP6 ainsi que sur le rejet d’une boucle singulière. Les callbacks Laplace et Z ouvrent l’éditeur à la demande, reçoivent le dessin, ferment l’éditeur et produisent les schémas équivalents. Les répétitions d’un calcul de démonstration avec les mêmes options réutilisent le résultat et les graphiques. Le banc UI donne 5,66 → 5,75 s à froid et 1,67 → 1,63 s à chaud. Le contre-essai alterné, sur 14 mesures par version, donne 0,833 → 0,838 s pour Laplace inverse et 0,608 → 0,626 s pour Z inverse. Les 16 scénarios existants et les nouveaux cas de schémas ont réussi.

Le retour de prise en main a conduit à rendre l’expression éditable depuis l’inspecteur, composer les fractions et les puissances, utiliser des entrées de sommateur positives et ajouter **Démêler les fils**. Le bouton conserve les positions des blocs, évite les obstacles lorsque l’espace le permet et pénalise les superpositions entre signaux distincts. Les jonctions se placent depuis un fil et l’accrochage reste actif. Refaire l’essai avec des boucles rapprochées avant l’intégration.

Le [prototype autonome](prototype_schemas/README.md) embarque un bundle minifié de 409 ko. L’essai sous R2026a Update 5 sur le bureau a confirmé le chargement local, la disponibilité des Pointer Events et de l’API de capture, ainsi que le pont dans les deux sens. L’essai à la souris a ajouté un gain et un fil à l’exemple de rétroaction, déplacé et supprimé le gain, puis restauré le gain et son fil par annulation. La confirmation MATLAB est passée de 6 blocs et 6 fils à 7 blocs et 7 fils après le branchement. Lors du contrôle final, environ 2,8 s se sont écoulées entre la demande d’ouverture et le signal prêt, dont 35 ms pour monter l’éditeur côté JavaScript. Ces valeurs sont des mesures ponctuelles sur le bureau.

- Ouvrir un `uihtml` uniquement à l’ouverture de l’éditeur. Embarquer une page HTML, une feuille de style, les ressources et un bundle JavaScript versionné dans le même répertoire ou ses sous-répertoires. Compiler le bundle en amont. À l’exécution, MATLAB charge les fichiers locaux et assure le pont d’événements.
- Garder la palette, l’inspecteur et le canevas dans la même page. Utiliser le glissement de maxGraph ou les Pointer Events dans le composant. Grouper chaque glissement, connexion, duplication et édition en une opération d’historique. Envoyer le schéma à MATLAB au clic sur **Résoudre**.
- Conserver un schéma JSON versionné, indépendant du rendu. Les blocs ont un identifiant, un type, des valeurs textuelles et des ports stables. Les connexions décrivent les ports source et cible. Le signe appartient au port du sommateur. Une jonction est explicite. Un croisement sans jonction ne change pas les équations.
- Prévoir Entrée, Sortie, Gain, Fonction de transfert, Sommateur, Intégrateur, Dérivateur, Retard discret et Jonction. La palette dépend du domaine Z ou Laplace. Les coordonnées et points de passage servent au rendu. Les expressions restent textuelles jusqu’à leur validation par le parseur MATLAB.
- Vérifier côté MATLAB les ports, connexions et entrées nécessaires. Écrire les équations des nœuds v = Gv + bu, puis isoler la sortie. Signaler un système singulier et conserver les fractions et hypothèses exactes. Réutiliser les opérations existantes pour les réponses. La stabilité externe et les modes internes masqués par des annulations demandent des vérifications distinctes.
- Le solveur est vérifié sur les schémas du TP6 6.9 à 6.12 et sur l’écho du TP5 5.23. La réduction dispose d’un curseur avant/après. Le TP6 6.11 vérifie aussi l’ordre des étapes de l’équation différentielle. Reste à rejouer le dessin de ces exercices en conditions réelles sur les deux postes, réseau coupé.

Documentation amont. [MATLAB uihtml](https://www.mathworks.com/help/matlab/ref/uihtml.html) · [maxGraph](https://maxgraph.github.io/maxGraph/docs/intro/) · [Licence maxGraph](https://github.com/maxGraph/maxGraph/blob/main/LICENSE) · [Glissement React Flow](https://reactflow.dev/examples/interaction/drag-and-drop) · [Licence React Flow](https://github.com/xyflow/xyflow) · [Drawflow](https://github.com/jerosoler/Drawflow) · [JointJS et licences](https://www.jointjs.com/license) · [Éditeur Simulink](https://www.mathworks.com/help/simulink/slref/librarybrowser.html)


## Refonte de la saisie

- Couche graphique et compatibilité historique ajoutées localement.
- Validation MATLAB R2026a et vérification de l’ergonomie en attente avant publication. Les corrections Fourier, l’éditeur de pôles-zéros et les nouvelles fonctions de filtres restent hors périmètre.

## Analyse Z depuis les pôles et zéros

- [x] Saisie structurée et sélection des résultats ; réutilisation des moteurs et approche géométrique.
- [ ] Exécuter les tests ciblés et vérifier le rendu sous R2026a (services MathWorks bloqués dans l’environnement courant).
- [ ] Validation utilisateur avant publication. Laplace et conception de filtres (5.25) restent hors périmètre.
