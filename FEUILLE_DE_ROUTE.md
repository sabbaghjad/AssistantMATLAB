# Feuille de route d’AssistantMATLAB

## Feuille de route actuelle

Le périmètre de l’examen porte sur le traitement des signaux et les systèmes LTI. Les circuits électriques sont exclus. Les sections historiques ci-dessous conservent le contexte du projet.

| Tranche | Portée et condition de validation |
| --- | --- |
| 1 · Réponse fréquentielle et énergie en bande | Validée par l’utilisateur. Réponse fréquentielle Fourier, Z et Laplace, énergie en bande et conception du coupe-bande FIR. Le TP5 5.25 f reste à automatiser avec l’option d’égalisation proposée. La cascade saisie manuellement est déjà vérifiable. |
| 2 · Éditeur graphique de schémas fonctionnels | Étude technique uniquement jusqu’à validation de la méthode de saisie. Le passage au développement dépend d’un essai de prise en main sur le bureau et le portable, réseau coupé. Si les gestes essentiels ne sont pas suffisamment fiables, reporter la fonctionnalité. |
| 3 · Relations et équations des systèmes | Compléments Z déjà validés. Conversion entre équation et H(z), calcul de la sortie, recherche de l’entrée et des conditions initiales. Les relations de systèmes et les équations différentielles couplées restent à développer. |
| 4 · Paramètres de systèmes | Identifier un gain et déterminer les intervalles de stabilité, avec traitement des frontières et des annulations. |
| 5 · Compléments des TP | Longue division en Z, séries de Fourier, reconstruction réglable et valeurs initiale et finale. Les calculs sur données échantillonnées suivent selon le besoin. |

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

### Intégration à valider avant développement

- Ouvrir un `uihtml` uniquement à l’ouverture de l’éditeur. Embarquer une page HTML, une feuille de style, les ressources et un bundle JavaScript versionné dans le même répertoire ou ses sous-répertoires. Compiler le bundle en amont. À l’exécution, MATLAB charge les fichiers locaux et assure le pont d’événements.
- Garder la palette, l’inspecteur et le canevas dans la même page. Utiliser le glissement de maxGraph ou les Pointer Events dans le composant. Grouper chaque glissement, connexion, duplication et édition en une opération d’historique. Envoyer le schéma à MATLAB au clic sur **Résoudre**.
- Conserver un schéma JSON versionné, indépendant du rendu. Les blocs ont un identifiant, un type, des valeurs textuelles et des ports stables. Les connexions décrivent les ports source et cible. Le signe appartient au port du sommateur. Une jonction est explicite. Un croisement sans jonction ne change pas les équations.
- Prévoir Entrée, Sortie, Gain, Fonction de transfert, Sommateur, Intégrateur, Dérivateur, Retard discret et Jonction. La palette dépend du domaine Z ou Laplace. Les coordonnées et points de passage servent au rendu. Les expressions restent textuelles jusqu’à leur validation par le parseur MATLAB.
- Vérifier côté MATLAB les ports, connexions et entrées nécessaires. Écrire les équations des nœuds v = Gv + bu, puis isoler la sortie. Signaler un système singulier et conserver les fractions et hypothèses exactes. Réutiliser les opérations existantes pour les réponses. La stabilité externe et les modes internes masqués par des annulations demandent des vérifications distinctes.
- Avant d’engager la tranche 2, vérifier sur les deux postes le dépôt depuis la palette, le déplacement libre, les fils port-à-port, un branchement sur fil, une rétroaction, la modification d’un signe, la sélection, la suppression, la duplication, l’historique, la grille et le zoom. Rejouer le schéma TP6 6.10 b et l’écho TP5 5.23. Mesurer la première ouverture, la réouverture et le coût de l’éditeur lorsqu’il reste fermé.

Documentation amont. [MATLAB uihtml](https://www.mathworks.com/help/matlab/ref/uihtml.html) · [maxGraph](https://maxgraph.github.io/maxGraph/docs/intro/) · [Licence maxGraph](https://github.com/maxGraph/maxGraph/blob/main/LICENSE) · [Glissement React Flow](https://reactflow.dev/examples/interaction/drag-and-drop) · [Licence React Flow](https://github.com/xyflow/xyflow) · [Drawflow](https://github.com/jerosoler/Drawflow) · [JointJS et licences](https://www.jointjs.com/license) · [Éditeur Simulink](https://www.mathworks.com/help/simulink/slref/librarybrowser.html)
