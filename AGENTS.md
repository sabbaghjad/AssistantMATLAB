# Consignes pour AssistantMATLAB

## Analyse et périmètre

- Utiliser le contexte déjà établi et les sections pertinentes de `CONTEXTE_PROJET.md` et [CHANGELOG.md](CHANGELOG.md). Consulter seulement les fichiers nécessaires à la tâche. Vérifier le comportement actuel dans le code ou les tests concernés si la documentation ne suffit pas.
- Consulter les TP, corrigés, rapports et benchmarks lorsqu’ils éclairent directement le problème. Réserver les audits globaux aux changements transversaux ou aux demandes explicites.
- Limiter le travail au périmètre demandé. Éviter les corrections et optimisations non sollicitées, les commandes redondantes et les comptes rendus disproportionnés.

## Exigences permanentes

- Application pédagogique en français pour ELE-265, sous MATLAB R2026a, utilisable entièrement hors ligne avec MATLAB et les toolboxes locales. Conserver la saisie libre, les opérations existantes, la copie des résultats, les différentes branches, les graphiques et leurs contrôles.
- La performance est une exigence permanente au même titre que l’exactitude mathématique et le fonctionnement hors ligne. La prendre en compte dès la conception de chaque fonctionnalité, y compris pour préserver les gains obtenus sur le portable. Préserver la stabilité, la lisibilité et la maintenabilité du code, l’ergonomie et la compatibilité avec MATLAB R2026a.
- Conserver les démarches existantes pendant toute optimisation du moteur. Préserver chaque étape, son ordre, son titre, ses explications, la propriété du cours, ses substitutions, ses équations intermédiaires, ses conditions de validité et la présentation de la réponse. Les extraits du cours fixent la méthode et la notation lorsque l’énoncé l’exige. Développer des règles générales, applicables aussi aux variantes des exercices.
- Conserver l’interface visuelle actuelle pendant les travaux de performance. Une évolution UI/UX se fait dans une tâche dédiée avec des vérifications d’interface et de démarches.
- Utiliser les données de l’énoncé et les hypothèses explicites. Conserver les paramètres libres sous forme symbolique. Une valeur de tracé via `trace=` sert au tracé. Une valeur via `param=` fait partie du calcul. Restituer les branches compatibles lorsque plusieurs supports ou régions de convergence sont possibles.

## Exactitude et affichage

- Traiter les régions de convergence, causalité, stabilité, frontières, annulations et multiplicités avec une méthode mathématiquement fiable. Couvrir les pôles simples, multiples et complexes, les cas presque dégénérés et les pôles près du cercle unité ou de l’axe imaginaire.
- Conserver les fractions rationnelles simples exactes, par exemple 1/2, 1/3, 3/4 et 5/7. Afficher les coefficients irrationnels en décimal avec une précision suffisante quand c’est pertinent, en indiquant les approximations là où la démarche l’exige. Conserver π, les exponentielles, les fonctions trigonométriques et les expressions à variables ou paramètres selon leur sens mathématique.
- Arrondir au formatage uniquement. Interdire la présentation d’un résultat flottant comme une fraction exacte par rationalisation heuristique. Garder les données internes à la précision nécessaire. Un arrondi de borne doit préserver l’information requise pour distinguer les régions et décider la stabilité.
- Séparer autant que possible résolution, construction de la démarche, écriture LaTeX et échantillonnage. Une voie numérique ou hybride est appropriée si elle préserve l’équivalence, le rendu attendu et les décisions exactes. Prévoir une voie symbolique pour les problèmes à paramètres, les cas mal conditionnés et les calculs insuffisamment certifiés.

## Conception et performances

- Lorsqu’un changement touche un parcours optimisé, consulter les optimisations pertinentes et leurs conditions d’application. Préserver les raccourcis certifiés, les réutilisations et les initialisations différées documentés.
- Réutiliser les moteurs et fonctions existants. Choisir les méthodes les plus rapides qui respectent les exigences d’exactitude. Privilégier les tables, les propriétés et les formules directes, ainsi que le calcul numérique lorsque la méthode est fiable. Réserver le calcul symbolique aux besoins d’exactitude, de certification ou de paramètres libres. Éviter les appels superflus à `simplify`, `solve`, `subs`, `expand`, `limit` et aux autres opérations symboliques coûteuses.
- Calculer une seule fois chaque résultat intermédiaire réutilisable. Partager ces résultats entre la réponse, la démarche et les graphiques lorsque les données et hypothèses coïncident. Réutiliser le LaTeX déjà produit si la forme affichée est identique. Garder distincts les calculs dont les paramètres de tracé diffèrent des données de résolution.
- Préserver les temps de démarrage, de navigation et de résolution existants lorsque les nouvelles fonctions sont inutilisées. Initialiser leurs composants et dépendances à la demande. Charger les ressources de l’éditeur graphique de schémas fonctionnels uniquement à son ouverture. Générer les graphiques demandés, réutiliser les composants graphiques et éviter les rafraîchissements redondants, notamment la reconstruction des cartes lors d’un simple changement de composante. Limiter les dépendances ainsi que la consommation de mémoire et de CPU.

## Développement et validation

- La campagne de performance documentée est clôturée. Utiliser la version stable optimisée comme référence de performance. Développer sur le bureau et récupérer les versions publiées depuis GitHub sur le portable. Observer la copie de travail et l’état distant avant d’éditer ou de publier.
- Adapter la validation au changement. Pour la documentation seule, vérifier les fichiers modifiés sans lancer MATLAB. Pour une modification mineure, faire des vérifications ciblées. Pour un bug, lancer les tests directement concernés. Pour une fonctionnalité, tester les nouveaux cas et les comportements existants potentiellement touchés. Pour une modification importante du moteur mathématique, lancer la suite complète de non-régression.
- Réutiliser les résultats de tests déjà réussis tant que le code et les conditions qui les rendent pertinents n’ont pas changé. Privilégier les sorties synthétiques et lire les journaux détaillés en cas d’erreur.
- Mesurer les performances uniquement si le changement peut affecter les temps ou les ressources. Cibler les parcours concernés avec [auditPerformances](tests/auditPerformances.m) ou [auditRefonteUI](tests/auditRefonteUI.m). Diagnostiquer et corriger toute régression significative et reproductible avant validation.
- Conserver un instantané avant toute nouvelle optimisation. Comparer les mêmes saisies, options de tracé, version MATLAB et périmètres. Isoler démarrage, calcul avec démarche, échantillonnage, dessin, changements d’onglet ou de composante. Faire des sessions indépendantes avec ordre alterné ou inversé et garder les mesures individuelles.
- Utiliser `timeit` pour le calcul isolé, `tic/toc` pour les parcours UI, et le Profiler pour localiser les appels et établir les causes. Désactiver le Profiler pendant le chronométrage principal. Rapporter gains, régressions et variabilité. La variation de mémoire du processus ne mesure pas son pic.
- Si le changement peut affecter le rendu, comparer les réponses, les démarches, le filtrage des régions et les données graphiques concernés. Réserver la comparaison complète des parcours aux changements qui la justifient. Couvrir par un test ciblé les calculs ou frontières susceptibles de régresser.
- ELE265_Interface est l’application de référence d’un ami. Consultation et exécution à des fins d’analyse uniquement. Garder ses fichiers intacts et adapter seulement les idées compatibles avec les démarches d’AssistantMATLAB.

## Documentation

- Seuls `AGENTS.md`, `CHANGELOG.md` et `README.md` à la racine sont versionnés. Les autres Markdown sont conservés localement et consultés lorsqu’ils sont disponibles.

- Maintenir `CONTEXTE_PROJET.md` et [CHANGELOG.md](CHANGELOG.md) à jour au fil des changements pertinents. Mettre à jour `AGENTS.md` lorsque les règles évoluent, `Catalogue_Saisie.md` lorsque les fonctionnalités ou syntaxes changent, et `FEUILLE_DE_ROUTE.md` lorsque l’avancement change.
- Modifier les sections concernées en conservant le format existant. Éviter les réécritures et les réaudits systématiques.
