# Contexte de reprise — AssistantMATLAB

## Version stable

AssistantMATLAB est une application pédagogique en français pour le cours ELE-265. Elle traite les signaux et systèmes et explique les calculs selon les paires et propriétés du cours. Elle fonctionne hors ligne avec les composants natifs de MATLAB et ses toolboxes locales.

La version stable comprend les trois phases d’optimisation et la réutilisation du LaTeX en Fourier directe. La campagne de performance est clôturée. Les futurs développements sont réalisés sur le poste de bureau, puis récupérés depuis GitHub sur le portable. Voir [AGENTS.md](AGENTS.md) et [CHANGELOG.md](CHANGELOG.md).

La refonte native est intégrée à `main`. La [documentation UI/UX](REFONTE_UI.md) décrit le panneau adaptatif et le protocole réseau coupé. Le 4 décembre 2026, l’utilisateur a validé la tranche 1 et les ajouts Z. Voir le [catalogue](Catalogue_Saisie.md) pour les saisies et la [feuille de route](FEUILLE_DE_ROUTE.md) pour le périmètre suivant.

## Parcours et architecture

La couche `champsSaisie.m` décrit les contrôles par opération et `saisieStructuree.m` compose ou répartit les chaînes historiques sans calcul symbolique. `Version2.m` collecte les valeurs au moment de résoudre. La validation MATLAB R2026a reste à effectuer.

| Entrée ou ensemble | Rôle |
|---|---|
| `AssistantMATLAB.m`, `src/Version2.m` | Point d’entrée puis construction de la fenêtre native. Ajout de `src/` et `tests/` au chemin MATLAB. Le callback `solve` route l’opération et alimente Réponse, Démarche et les onglets graphiques. `updateHints` fournit les exemples et contrôles du mode. `showAnswer` et `copyAnswer` gèrent la réponse et la copie par branche. |
| `optionsEnonce`, `parametresSignal`, `formeSignal`, `expressionRationnelleZ`, `expressionSpectrale`, `operandesConvolution` | Lecture des options, reconnaissance des formes, analyse rationnelle ou spectrale et séparation des opérandes. Voir `syntaxReminder.m` pour l’aide des champs et `Catalogue_Saisie.md` pour les expressions et la syntaxe historique. |
| `fourierProprietes`, `fourierComposee`, `fourierFenetres`, `fourierCardinalDirect`, `fourierInverse` | Fourier directe et inverse. Reconnaissance de paires et application des propriétés, dont la linéarité, les décalages, l’échelle, la modulation et la dérivation selon la saisie. Gestion de fenêtres, sinus cardinaux, exponentielles et impulsions. |
| `fourierConvolution`, `fourierModulation`, `fourierPeriodisation`, `fourierEnergie`, `densiteSpectrale`, `fourierEchantillonnage`, `echantillonnerSpectre`, `filtrerSpectreEchantillonne`, `comparerSpectres` | Opérations Fourier complémentaires, énergie de Parseval ou densité, replicas spectraux, restitution et comparaison. Plusieurs opérations sont reconnues dans l’expression sous Fourier directe. Les menus dédiés sont Directe, Inverse, Énergie, Échantillonnage et Comparer les spectres. |
| `editeurSignal`, `fourierSignalDessine`, `fourierCourbes`, `spectreFenetres` | Dessin de signal, conversion vers une forme exploitable, évaluation des courbes et des spectres. |
| `transformeeLaplace`, `directeLaplace`, `inverseLaplace`, `racinesLaplace`, `equationDifferentielleLaplace` | Laplace directe/inverse, réponse à une entrée, réponse à l’échelon et équations différentielles. Division polynomiale, pôles et zéros, distinction des régions, fractions partielles, impulsions et termes exponentiels. |
| `transformeeZ`, `directeZ`, `inverseZ`, `brancheZ`, `equationDifferencesZ`, `realisationFiltreZ` | Z directe/inverse, équations aux différences, fonctions de transfert, réponse impulsionnelle ou à l’échelon, suite quelconque et réalisations de filtre. Cas unilatéraux lorsque le problème l’impose, notamment avec conditions initiales. |
| `paireFourier`, `paireCardinale`, `catalogueLaplace`, `catalogueZ`, `etapeLaplace`, `etapeZ`, `etapeCalcul`, `demarcheFormes`, `regrouperEtapesLaplace` | Paires et propriétés encodées dans des fonctions locales. Construction des titres, formules de référence, substitutions, applications et regroupements. Les PDF servent à consulter le cours. Les catalogues exécutables sont dans `src/`. |
| `latexCalcul`, `latexSaisieZ`, `fractionZParPuissances`, `latexFenetre`, `notationCours`, `texteCalcul` | Formatage symbolique, conventions du cours, affichage des puissances de z adaptées à la démarche et conversion de texte. |
| `tracerZ`, `tracerLaplace`, `tracerRealisationZ` | Suite en tiges, réponse temporelle, carte des régions et pôles/zéros, schéma de filtre. La carte est réutilisée lors d’un changement de composante seule. |

### Saisie, moteur et sortie

- Saisir une expression ou une égalité reconnue, suivie d’options séparées par des points-virgules. Exemples `exp(-2*t)*u(t)`, `H(s)=2*(s+1)/((s+4)*(s-1)); intervalle=-4,8`, `H(z)=1/((1-z^-1/2)*(1-2*z^-1)); intervalle=-20,35`. En Z, `q` représente z⁻¹. Une donnée `param=a=2` s’applique au calcul. Une donnée `trace=a=2` fixe un paramètre de tracé dans les parcours qui la prennent en charge. Les options `support`, `rocMin`, `rocMax`, `intervalle` et `condition` sont interprétées selon l’opération. Les hypothèses temporaires déclarées par le moteur doivent être restaurées.
- Fourier combine règles de reconnaissance, paires du cours, algèbre symbolique et échantillonnage numérique. Les paires historiques restent dans `fourierProprietesSimple`. Le repli `fourierComposee` décompose les expressions composées et combine les propriétés. Une multiplication temporelle par un signal à raies utilise une convolution fréquentielle exacte par décalages pondérés. La dualité réutilise les paires rationnelles du moteur inverse (pôle unique de multiplicité 1 ou 2). Les cas non certifiés de produits ou convolutions de distributions sont refusés. Selon le parcours, une expression réellement équivalente peut être affichée avec les paires et conditions du cours. Le moteur distingue les raies des courbes continues. L’inverse Fourier peut renvoyer une fonction de tracé différé.
- Laplace réduit la fraction, résout les racines et multiplicités, prépare les résidus exacts et choisit le côté selon la partie réelle des pôles et la région de convergence. Il applique les paires à chaque branche. Dans le cas temporel, les termes conjugués peuvent former une oscillation réelle. Des signaux à support borné et des facteurs exponentiels requièrent un traitement particulier des zéros et singularités amovibles.
- Z réduit l’expression, effectue la division en q et calcule les fractions partielles. La reconstruction symbolique contrôle la décomposition. Les modules des pôles délimitent les régions. Les branches possèdent notamment des bornes symboliques, leur libellé, une formule, une version à copier et une fonction d’échantillonnage. La stabilité repose sur l’inclusion du cercle unité et la causalité dépend du support et de la région. L’ordre des coupures doit être établi avant d’accepter une branche paramétrique. Les échelons et équations aux différences ont leurs propres démarches, incluant les conditions initiales le cas échéant.
- Les solveurs spécialisés rendent des structures et listes de lignes. Une ligne de démarche contient en général un type `title`, `text` ou `eq` et son texte. La construction de la démarche s’appuie sur la paire ou propriété, puis les paramètres et l’application. `Version2.writeRows` gère les libellés dans la grille et `showAnswer` met en forme la réponse. La copie utilise son propre texte lorsque prévu. `latexCalcul` produit le texte et un indicateur d’arrondi. Il conserve les petits rationnels exacts selon les seuils du code, les constantes nommées pertinentes et les expressions à variables. Il adapte l’écriture décimale au format du cours. `brancheZ` peut conserver la borne exacte visible lorsque son arrondi masquerait une distinction utile.
- `Version2.refreshZ` actualise la branche ou la composante sélectionnée. Les données calculées, les valeurs numériques de tracé et la présentation doivent rester indépendantes lorsque possible. L’affichage des axes et les vecteurs tracés font partie de la comparaison différentielle.
- `Version2.m` conserve aussi des routines génériques en fin de callback. Une recherche de `residue` ou `residuez` peut y conduire. Suivre le parcours depuis le callback de l’opération avant de conclure que cette routine alimente les cas mesurés lors de l’audit comparatif.

## Optimisations et choix techniques

### Analyse Z depuis les pôles et zéros

`analysePolesZerosZ` reçoit les racines exactes depuis Z → Inverse, annule les paires identiques, détermine les frontières par les modules des pôles réduits et les extrémités par l’origine et les degrés. Le cercle unité est testé strictement entre les bornes. Les racines fournies sont réutilisées dans la réponse fréquentielle ; sa démarche Z d’analyse est concise (transfert, substitution, module et phase par point) ; l’inverse n’est appelé que pour h[n], avec les branches demandées. Le tracé est différé et aucune conception de filtre n’est modifiée. Validation ciblée MATLAB en attente (5202).

### Tranche 1 et compléments Z

- `reponseFrequentielle` contrôle l’inclusion du cercle unité ou de l’axe imaginaire avant d’interpréter la substitution. Le mode `formelle` l’identifie comme une évaluation algébrique hors RdC. Les points choisis sont évalués symboliquement, et les courbes utilisent les facteurs et multiplicités déjà calculés. `spectreReponse` déduit la réponse d’une équation LTI ou utilise la réponse donnée, puis applique le produit aux courbes et pondère chaque Dirac à sa fréquence.
- Le coupe-bande FIR place directement les zéros conjugués à l’angle déterminé par `f0/Fe`, avec un zéro double à 0 Hz ou à Nyquist. Il fournit les racines à l’analyse sans relancer leur recherche. Le 5.25 f reste manuel pour la construction du correcteur. L’analyse accepte la cascade déjà calculée.
- `fourierEnergieBande` intègre le carré du module pondéré sur des bandes disjointes selon Parseval. Une primitive arctangente donne un résultat exact pour les spectres du premier ordre admissibles. Le repli numérique est indiqué comme approché et signale les problèmes de convergence.
- `conversionRecurrenceZ` isole les coefficients de la récurrence, ou relit la fraction réduite via la réalisation directe. Le rapport B/A décrit le système au repos. La réponse temporelle réutilise `equationDifferencesZ` et `inverseZ`. Avec une sortie imposée, le solveur unilatéral identifie les conditions de y par coefficients ou isole X après correction des valeurs passées. Le parcours suppose une réalisation causale à coefficients constants et des suites prises en charge par la transformée en Z. Une entrée qui exigerait une avance est rejetée.
- Les sorties en Z privilégient la notation en puissances négatives de z. Le symbole interne `q` reste disponible pour les anciens calculs et les anciennes saisies compatibles. Les tests ciblés couvrent le TP5 5.18 a et b, les quatre formes de filtre, l’encoche à 60 Hz, les frontières de convergence et l’énergie du TP4.

**Phase 1.** Réduction du travail UI et Fourier redondant. Réutilisation des libellés par type et position, mise à jour groupée de la hauteur de grille, évitement des effacements d’axes déjà vides, initialisation différée de la grille spectrale. Réutilisation des résultats Fourier entre résolution et tracé lorsque les paramètres sont identiques. Les tracés nécessitant leurs propres paramètres utilisent un aperçu séparé. L’inverse Fourier propose un calcul à la demande. Lors d’un changement de composante Z ou Laplace, les traceurs évitent la reconstruction de la carte. Sur le bureau avec interface, en secondes. Fenêtres Fourier 0,502 → 0,211, inverse Fourier 0,591 → 0,331, Laplace inverse 1,396 → 1,004, inverse Z 1,269 → 0,804, ouverture froide 6,282 → 4,910, premier calcul Fourier 2,327 → 2,462. Le relevé portable de phase 1 a donné environ 32 % de gain médian pour 14 résolutions et un démarrage plus lent.

**Phase 2.** `racinesLaplace` réutilise le degré à moins que le polynôme change en retirant une exponentielle. Le nombre de racines distinctes peut établir que toutes sont simples. `inverseLaplace` réutilise le LaTeX des fractions partielles et les contributions par terme et côté. `inverseZ` réutilise contribution, texte et échantillonneur par terme et côté et évite la dérivée finale inutilisée. Caches locaux à une résolution. Les sorties de dix parcours restent identiques. Sur le bureau, le calcul isolé Laplace passe de 0,758 à 0,574 s et Z de 0,526 à 0,426 s. Les interfaces passent respectivement de 1,252 à 1,053 s et de 0,942 à 0,837 s. Le démarrage à chaud passe de 1,455 à 1,537 s.

**Phase 3.** Dans `inverseZ`, quand le nombre de racines distinctes correspond au degré exact, les résidus simples se calculent avec R(r)/D′(r) en une substitution groupée. Les pôles multiples gardent le traitement par divisions et dérivées. La reconstruction reste vérifiée. `transformeeZ.polynomialZeros` écarte les dérivées de multiplicité lorsqu’elles sont déjà connues et utilise un repli algébrique `root` lorsque le compte est incomplet. `inverseZ.poleContribution` peut échantillonner un terme simple dont le pôle positif est exactement une puissance de deux par `pow2`. La vérification de la base est symbolique. Les gains complexes, paramètres, cas sous-normaux, débordements et indices hors domaine du raccourci utilisent la voie habituelle. Le texte, les limites et les expressions copiées gardent leurs calculs propres. `latexCalcul` mémorise au plus 256 rendus de scalaires entiers ou rationnels exacts, avec leur indicateur d’arrondi.

### Comparaison avec ELE265_Interface et voies écartées

- ELE265_Interface répartit formulaires, analyse de saisie, modules par chapitre et cartes de résultats entre `ELE265_Exercices`, `ELE265_Expression`, les scripts `ELE265_Ch4/5/6_*` et `ELE265_Resultats`. L’interface exécute le script avec `evalc/run` et récupère un journal et des variables pour reconstruire la synthèse. Elle utilise des figures de calcul masquées puis un PNG à la première consultation. AssistantMATLAB travaille avec des structures, les propriétés du cours et des axes intégrés qui affichent la branche sélectionnée.
- Les modes rationnels ELE265 partent de vecteurs de coefficients et utilisent des méthodes numériques avec tolérance, dont `roots`, des résidus et `polyval`. Des modes symboliques existent aussi. Sur les cas communs du bureau en phase 2, ELE265 résout le calcul isolé Laplace/Z en 0,011/0,015 s et l’interface native en 3,198/3,756 s. AssistantMATLAB phase 2 mesure 0,574/0,426 s et 1,053/0,837 s. Les parcours natifs n’instancient pas les mêmes graphiques et le calcul inclut des démarches différentes. Fourier directe native est passée de 0,236 à 0,218 s chez AssistantMATLAB, contre 0,139 s chez ELE265.
- Passage intégral à `roots`, `residue`, `residuez` ou `polyval` pour décider les régions écarté. Exemple vérifié sur (1 ± 2⁻³⁰). La conversion du polynôme développé en double écrase (1−2⁻⁶⁰) à 1. Les deux pôles deviennent confondus et `polyval` donne zéro au point 1 alors que la valeur exacte est −2⁻⁶⁰. L’application conserve les deux bornes et l’étroite région stable.
- Rationaliser heuristiquement des doubles, fusionner des pôles par une tolérance universelle, simplifier les démarches pour gagner du temps et reconstruire l’interface d’ELE265 ont été écartés. Le repli `sym(roots(...))` retiré en phase 3 mélangeait racines approchées et objets symboliques. Les voies spécialisées exactes, puis l’échantillonnage numérique des cas certifiés, restent l’approche de référence. MathLive avait déjà été retiré en novembre 2026. L’application utilise le rendu MATLAB local.
- Les neuf fichiers de l’application de référence sont restés identiques lors de la comparaison.

## Résultats consolidés de phase 3

Durées en secondes. Chaque valeur agrège deux sessions par version dans l’ordre avant/après/après/avant. Les parcours à chaud sont des médianes de cinq callbacks par session, avec `drawnow`. L’ouverture froide est la première fenêtre dans un processus MATLAB déjà lancé. Le premier callback a une mesure par session. Les calculs sans graphique utilisent `timeit` et incluent la démarche. Une variation négative indique une baisse du temps.

| Scénario | Périmètre | Bureau avant → après | Portable avant → après | Δ bureau | Δ portable |
|---|---|---:|---:|---:|---:|
| Ouverture | froid | 5,080 → 4,966 | 11,782 → 11,145 | -2,2 % | -5,4 % |
| Ouverture | chaud | 1,435 → 1,372 | 2,913 → 2,864 | -4,4 % | -1,7 % |
| Fourier directe | premier callback | 1,645 → 1,690 | 3,781 → 3,784 | 2,7 % | 0,1 % |
| Fourier directe | interface native | 0,228 → 0,200 | 0,404 → 0,478 | -12,1 % | 18,3 % |
| Fourier directe | calcul et démarche sans graphes | 0,097 → 0,091 | 0,193 → 0,212 | -5,8 % | 10,1 % |
| Laplace inverse | interface native | 1,049 → 0,966 | 2,051 → 2,111 | -8,0 % | 3,0 % |
| Laplace inverse | calcul et démarche sans graphes | 0,559 → 0,532 | 1,126 → 1,120 | -4,7 % | -0,5 % |
| Z inverse | interface native | 0,826 → 0,638 | 1,631 → 1,420 | -22,8 % | -12,9 % |
| Z inverse | calcul et démarche sans graphes | 0,434 → 0,288 | 0,856 → 0,621 | -33,7 % | -27,4 % |

Les gains Z sont présents dans les deux passages du portable. Le Profiler y confirme 55 → 22 appels à `subs` et 3 → 1 à `quorem`. Le temps d’échantillonnage causal des 56 indices −20 à 35, sans dessin, passe de 20,335 à 0,029 ms sur le portable et de 10,312 à 0,014 ms sur le bureau. La voie rapide s’applique à l’exemple de pôles binaires et à ses conditions d’admissibilité. Les nouvelles durées après optimisation du portable valent environ 2,23 fois celles du bureau pour le callback Z et 2,16 fois pour le calcul Z isolé.

**Validation.** Les deux machines ont réussi les 15 tests MATLAB. Les dix parcours de rendu donnent des réponses, démarches et données graphiques identiques. Les dix cas dédiés Z couvrent pôles simples, multiples, complexes, annulation, proximité de l’unité, frontière (1 ± 2⁻³⁰), pôle unité, paramètre libre, gain irrationnel et avance. L’écart maximal observé sur les échantillons est nul, pour une tolérance de 2 × 10⁻¹³ × max(1, |référence|) par échantillon.

**Mesure complémentaire sur le portable.** La réutilisation du LaTeX de Fourier directe réduit le temps du callback à chaud de 339 à 293 ms sans tracé (**13,6 %**) et de 486 à 453 ms avec tracé (**6,8 %**). Dans ce scénario, le Profiler relève six puis cinq appels à `latexCalcul`. Le gain se situe dans le callback et le calcul isolé avec démarche est resté autour de 196 à 198 ms. `fourierProprietes` fournit le texte final en sixième sortie. `Version2.showProperties` le réutilise pour la réponse. Le rendu d’un terme est repris lorsque sa forme est identique à la forme simplifiée finale. Les autres formes reprennent le formatage ordinaire.

Les tableaux résument les campagnes historiques. Les archives, profils et journaux de ces campagnes sont des résultats de travail locaux. Les deltas mémoire relevés pendant l’audit sont des instantanés du processus MATLAB.

## Suite du développement

Les tranches 1 et 2 sont validées. La tranche 2 intègre à `main` l’éditeur des opérations **Laplace et Z → Schéma fonctionnel**. Le [lancement autonome](prototype_schemas/README.md) reste disponible. La fenêtre `uihtml` charge maxGraph 0.25.2 et ses ressources locales à son ouverture. L’éditeur garde les gestes et l’historique côté JavaScript et transmet un JSON versionné à MATLAB sur demande. Le JSON décrit le domaine, les blocs, les expressions, les ports signés et les fils. La [feuille de route](FEUILLE_DE_ROUTE.md) consigne les validations et les essais encore à effectuer sur le portable et réseau coupé.

Les sommateurs créés ont des entrées positives. Une branche de retour négatif emploie un gain négatif. La composition MathML concerne l’affichage et conserve la saisie brute dans le JSON. Le routage demandé par l’utilisateur recalcule les chemins des fils côté JavaScript et groupe le résultat en une opération d’historique. Le champ graphique `side` fixe le côté de départ ou d’arrivée du fil. Les identifiants et le rôle des ports sont conservés pendant leur déplacement.

Le solveur élimine les signaux par substitution et utilise une résolution matricielle si aucun pivot diagonal ne convient. La fonction de transfert, la réduction et le retour unitaire sont disponibles dans les deux domaines. En Laplace, l’équation différentielle est déduite au repos initial et le classement du paramètre réel distingue les régions de convergence possibles. Un résultat identique est réutilisé tant que le schéma, les cases cochées, le nom du paramètre et l’option de tracé restent identiques. La trace graphique capture les coefficients avant et après chaque transformation uniquement lorsqu’elle est demandée. Le curseur réutilise un seul axe et conserve les données graphiques et les libellés déjà consultés. En réduction guidée, le solveur reconnaît d’abord les boucles fermées, les branches parallèles et les cascades des règles 3, 2 et 1. La substitution intervient quand ces motifs ne suffisent pas. Les boutons précédent et suivant utilisent le même affichage que le curseur. L’onglet Démarche affiche les mêmes transformations et formules graphiques. La stabilité du schéma affiche séparément les intervalles du paramètre et les bornes de la RdC. Les racines de l’exemple numérique sont chargées au premier affichage du cas, puis réutilisées. Le dessin d’origine utilise les positions et polylignes transmises par l’éditeur. Le solveur traite un système LTI à une entrée et une sortie, avec des blocs rationnels dans le domaine choisi. La stabilité est celle de la relation entrée-sortie. Le classement exact traite un paramètre réel, des facteurs réels d’ordre un ou deux et des frontières polynomiales jusqu’au quatrième degré. Les dessins sont conservés en mémoire pendant la session.

La configuration énergétique expliquait l’essentiel des mauvaises performances du portable, selon le retour de l’utilisateur. Les performances sont maintenant satisfaisantes. Les gains du changement LaTeX viennent d’une campagne distincte. Le banc général reste disponible pour les futures régressions. Les anciennes tranches 3, 4 et 5 sont suspendues. La prochaine feuille de route sera définie avec l’utilisateur autour de l’ergonomie, de la couverture des exercices de révision et de la préparation finale du projet.

## Lancement et validation

Depuis la racine du projet dans MATLAB R2026a, avec Symbolic Math Toolbox et Signal Processing Toolbox installées localement.

~~~matlab
AssistantMATLAB
r = runtests({'tests/TestAssistantMATLAB.m','tests/TestPerformanceAssistantMATLAB.m'});
assertSuccess(r)
~~~

Les fichiers `tester*.m` sont utilisés par la première suite. Le contrôle Fourier vérifie le LaTeX du spectre pour les cas et variantes existants et pour un spectre de référence nul. Les fonctions `verifierRenduPhase3` et `verifierPhase3` permettent, si nécessaire, de comparer une copie de référence externe et la version de travail. La seconde vérifie aussi les branches Z et leurs échantillons.

~~~matlab
projet = pwd;
reference = 'D:/chemin/vers/une-copie-de-reference';
destination = fullfile(projet,'output','verification');
if ~isfolder(destination), mkdir(destination); end
addpath(fullfile(projet,'tests'))
verifierRenduPhase3(reference,projet,fullfile(destination,'rendu.csv'))
verifierPhase3(reference,projet,destination)
~~~

Pour une future comparaison, lancer le banc dans une session MATLAB neuve pour chaque version et utiliser un dossier de sortie distinct. Le banc conserve les durées `tic/toc`, les mesures `timeit` et les profils MATLAB. Les versions de comparaison peuvent être extraites de Git dans des dossiers séparés.

~~~matlab
addpath('tests')
auditPerformances('output/mesure-candidat', false)
~~~

Sur le portable, la branche stable est récupérée depuis GitHub avec `git pull --ff-only` depuis la branche `main` si la copie locale est propre.
