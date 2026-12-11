# Catalogue de saisie

## Interface de saisie structurée

Le champ **Expression mathématique** contient le signal, le spectre, la fraction ou l’équation. Les champs en dessous dépendent de la notion, de l’opération et du calcul. Complète seulement les données de l’énoncé. **Paramètres avancés** donne accès aux options secondaires, dont les bornes de RdC. L’aide contextuelle de l’application explique les champs sans syntaxe à points-virgules. Le présent catalogue reste une référence pour les expressions et la compatibilité historique. Les champs facultatifs sont vides par défaut. **Exemple** charge une saisie complète.

- Une condition, une affectation ou une valeur initiale par ligne dans les champs à plusieurs lignes (ex. `a>0`, `a=1/2`, `y[-1]=0`). Les fractions et les expressions symboliques restent du texte.
- Le support et la stabilité BIBO sont deux indications indépendantes. Les bornes de RdC de l’entrée X(s) sont distinctes de celles du système H(s).
- En Fourier directe, T est la période mathématique, tandis que le nombre de périodes et les indices de copies concernent le tracé. Les trois coefficients a, b, c représentent a·x(b·t+c).
- En réponse fréquentielle Z, Fe est en Hz ; les points et l’intervalle sont en rad/échantillon sans Fe, en Hz avec Fe. En Laplace et Fourier, les pulsations sont en rad/s.
- Les substitutions de paramètres restent disponibles uniquement dans la syntaxe historique : `param=` pour le calcul, `trace=` pour le tracé, et affectation simple en Fourier directe. Il n’y a plus de champs dédiés.
- Les conditions initiales, les entrées et les sorties imposées sont séparées selon le mode de résolution. Si le moteur exige une excitation directement dans la récurrence, écris-la dans son membre droit.

**Ancienne syntaxe :** les tableaux ci-dessous restent la référence exacte des moteurs. Tu peux toujours coller une expression complète utilisant des points-virgules dans le champ principal. Avec **Répartir la saisie**, les options reconnues sont transférées dans les champs. Une option non répartissable ou un doublon déclenche un message. Si des champs sont déjà remplis, répartis d’abord la saisie historique ou vide les champs avant de résoudre.

## Rectangles et triangles

Le premier argument reprend ce qui est entre parenthèses. Le deuxième reprend l’indice, qui donne la largeur totale. Les crochets entourent les indices composés.

| Sur ta feuille | Dans la saisie |
| --- | --- |
| Π₄(t) | `rect(t,4)` |
| Π₄(t − 1) | `rect(t-1,4)` |
| Π\[ωₑ\](ω) | `rect(omega,omegae)` |
| Λ₄(t − 1) | `trian(t-1,4)` |
| Λ\[4ω₀\](ω) | `trian(omega,4*omega0)` |
| Λ\[4ω₀\](ω − kωₑ) | `trian(omega-k*omegae,4*omega0)` |

## Fourier → Directe

| Sur ta feuille | Dans la saisie |
| --- | --- |
| Somme de fenêtres décalées | `-rect(t+3.5,3)+trian(t-1,4)` |
| Dérivée d’un signal dont le spectre est donné | `diff(x(t),t,1)`, référence : `X(omega)=10/(4+1i*omega)` |
| Produit de deux cosinus | `cos(t)*cos(10*t)` |
| Dérivée d’un signal décalé | `diff(x(t-t1),t,3)`, spectre dans le champ de référence |
| Pondération temporelle et décalage | `(t-t0)*x(t-t0)`, spectre dans le champ de référence |
| Dualité d’une paire exponentielle | `4/(5+1i*t)^2` |
| Modulation et changement d’échelle | `exp(1i*w0*t)*x(2*t-4)`, spectre dans le champ de référence |
| Convolution de deux signaux | `exp(-t)*u(t)@exp(-2*t)*u(t)` |

Le bouton **Dessiner une fenêtre** permet de composer un motif à partir de formes. Le dessin produit une expression que tu peux modifier dans la saisie. Les opérations sont composables par sommes, produits, puissances entières usuelles, dérivées imbriquées et convolution. Le champ **Signal / spectre de référence** accepte `X(omega)=…` ou `x(t)=…`. Les paramètres libres restent symboliques. La multiplication temporelle utilise la convolution fréquentielle avec le facteur 1/(2*pi), résolue par décalage lorsqu’un spectre est une somme finie de Dirac. Les convolutions de deux spectres continus sans paire reconnue et les produits de distributions incompatibles restent limités.

| Après le point-virgule | Rôle |
| --- | --- |
| `X(omega)=…` ou `X(w)=…` | Spectre de référence pour une opération sur `x(t)`. |
| `a=-2,b=-1,c=5` | Transforme un motif en (a·x(bt+c)). Les trois valeurs se saisissent ensemble. |
| `T=11` | Période de répétition du motif. |
| `nb=3` | Nombre de périodes à afficher. Utiliser avec `T`. |
| `n=-1,0,1` | Indices des copies à tracer. Utiliser avec `T`. |
| `intervalle=-5,5` | Bornes du tracé temporel pour les formes qui l’acceptent. |
| `a=2` | Valeur affectée directement à un paramètre dans les formes qui l’acceptent. |

## Fourier → Inverse

| Saisie | Après le point-virgule |
| --- | --- |
| Spectre seul ou préfixé par `X(omega)=`. Le spectre compatible copié depuis Directe peut être collé tel quel. | Aucune option. |

Les paires reconnues comprennent les rectangles, triangles, sinc, raies et fractions exponentielles prises en charge. Pour la restitution du cas triangulaire du TP4, copie le spectre échantillonné, colle-le dans **Inverse**, puis ajoute `*rect(omega,omegae)` à l’expression copiée. Le moteur reconnaît le produit dans les configurations prévues pour cette restitution.

## Fourier → Énergie

| Calcul | Exemple de saisie | Après le point-virgule |
| --- | --- | --- |
| Densité spectrale | `exp(-2*t)*(u(t)-u(t-1))` | Aucune option. |
| Parseval | `sinc(t)` | Aucune option. |
| L’un ou l’autre à partir d’un spectre | `X(omega)=rect(omega,2)` | Aucune option. |
| Énergie en bande | `20*exp(-2*t)*u(t); bandes=0,2*sqrt(3); miroir=oui; facteur=40` | Bandes en rad/s. Séparer les paires de bornes par `\|`. `miroir=oui` ajoute les intervalles négatifs. Le facteur vaut 1 par défaut. |

## Réponse fréquentielle

| Notion | Exemple | Résultat et options |
| --- | --- | --- |
| Fourier | `y'(t)+y(t)=x(t); x(t)=sinc(t)/pi` | Calcul de `Y(omega)=H(omega)*X(omega)`. Le système peut aussi être donné par `H(omega)=…`, ou par `H(s)=…` avec sa RdC. L’entrée peut être donnée par `X(omega)=…`. Les Dirac gardent leurs poids dans la démarche. |
| Z | `H(z)=3*(1+z^-2); support=causal; Fe=120` | Décision sur le cercle unité, module, phase et lecture par les distances aux pôles et zéros. `points=0,pi/2,pi` en rad/échantillon par défaut. Avec `Fe=`, les points et les bornes du tracé sont en Hz. |
| Laplace | `H(s)=s^2/(s+10)^2; support=causal; points=1,10,100` | Décision sur l’axe imaginaire, valeurs aux points choisis et Bode en rad/s. `intervalle=0.1,1000` règle la plage logarithmique. |

En Z et Laplace, utiliser les indications de support ou les bornes données dans l’énoncé. Lorsqu’une évaluation est demandée malgré une RdC incompatible, `formelle` affiche la substitution algébrique avec son statut.

| Après le point-virgule | Rôle |
| --- | --- |
| `points=0,pi/2,pi` | Points en Z dans la bande de Nyquist. En Laplace, choisir des pulsations positives ou nulles. |
| `intervalle=-10,10` | Étendue du tracé en Fourier, en rad/s. En Z, rester dans la bande de Nyquist. En Laplace, les bornes de l’axe logarithmique sont strictement positives. |
| `param=a=2` ou `trace=a=2` | Valeur du calcul ou valeur de tracé, dans les parcours qui utilisent un paramètre. Une valeur de tracé seule ne suffit pas à établir la RdC. |
| `condition=a>0` | Hypothèse sur un paramètre de la fraction rationnelle en Z ou Laplace. |

En Fourier, le filtrage d’une raie pondère un Dirac simple à sa fréquence. L’entrée et le système doivent avoir des formes compatibles avec la transformation ou le produit demandé.

Dans **Z → Réponse fréquentielle → Filtre coupe-bande**, saisir `Fe=480; f0=60` pour construire le filtre FIR du TP5 5.25. Les deux fréquences sont en Hz et `f0` doit être comprise entre 0 et `Fe/2`. La réponse donne `H(z)` en puissances de `z^-1`. Le tableau évalue par défaut 0 Hz, la fréquence à supprimer et Nyquist. `points=` et `intervalle=` permettent de choisir les fréquences du tableau et les bornes du tracé.

Pour vérifier le correcteur du TP5 5.25 f après l’avoir trouvé, sélectionne **Analyser H(z)** et saisis `H(z)=(1-sqrt(2)*z^-1+z^-2)*(1+z^-1/sqrt(2)); support=causal; Fe=480; points=0,60,240`.

## Fourier → Échantillonnage

| Avant le point-virgule | Après le point-virgule |
| --- | --- |
| Signal `x(t)` que le moteur peut transformer ou spectre `X(w)` (ou `X(omega)`). | `omegae=8` ou `omegae=4*omega0` est facultatif pour les deux entrées. Sans option, la réponse garde `Te` symbolique. Un tracé de raies demande des valeurs numériques. |

- `4*cos(20*t)+2*sin(40*t); omegae=100` affiche quatre raies par période de 100 rad/s.
- `4*cos(20*t)+2*sin(40*t); omegae=60` superpose des paires de raies dont les poids complexes s’additionnent.
- `x(t)=exp(-t^2); omegae=8` donne des répliques d’un spectre gaussien.
- `2*sinc(3*t); omegae=10` donne des répliques rectangulaires.
- `2*sinc(3*t)^2; omegae=8` donne des répliques triangulaires qui se recouvrent.
- `X(omega)=trian(omega,4); omegae=2` échantillonne un spectre saisi directement.

## Fourier → Comparer les spectres

| Avant le premier point-virgule | Après chaque point-virgule |
| --- | --- |
| Un spectre saisi ou copié depuis **Directe** ou **Échantillonnage**. | Colle le spectre suivant. Un graphique par spectre, dans l’ordre de saisie. |

Les spectres symboliques donnent un croquis.

## Z → Directe

Pour une convolution, sépare les suites par `@` avant le point-virgule. Ex. `delta[n-2]@(0.5^n*u[n])`.

En Z directe, l’application traite la suite saisie comme une réponse impulsionnelle pour le diagnostic du système.

| Sur ta feuille | Dans la saisie |
| --- | --- |
| Exponentielle retardée | `a^(n-1)*u[n-1]` |
| Sinusoïde causale | `sin(omega0*n)*u[n]` |
| Suite bilatérale | `a^abs(n); condition=abs(a)<1; condition=a~=0` |

| Après le point-virgule | Rôle |
| --- | --- |
| `support=causal` ou `support=n>=0` | Indique un support à partir de n = 0. |
| `support=anticausal` ou `support=n<0` | Indique un support pour n < 0. |
| `condition=abs(a)<1` | Hypothèse de l’énoncé. Répéter `condition=` au besoin. |
| `intervalle=-5,12` | Bornes du tracé en indices n. |

## Z → Inverse

Avec **Réponse à l’échelon**, saisis `H(z)=…` ou la fraction seule. Si tu as déjà calculé la transformée de la réponse à l’échelon, indique `S(z)=…`.

Choisis **Réponse impulsionnelle** pour étudier un système à partir de H(z), ou **Suite quelconque** pour retrouver une suite et sa RdC. Sans support ni bornes, les branches compatibles sont proposées. Le tracé permet de choisir la région et la composante.

| Après le point-virgule | Rôle |
| --- | --- |
| `support=causal` ou `support=n>=0` | Sélectionne la suite causale. |
| `support=anticausal` ou `support=n<0` | Sélectionne la suite anticausale. |
| `support=bilateral` | Sélectionne les branches bilatérales. |
| `rocMin=1/2` | Rayon intérieur exact de la RdC. |
| `rocMax=2` | Rayon extérieur exact de la RdC. |
| `condition=abs(a)<1` | Hypothèse de l’énoncé. Répéter `condition=` au besoin. |
| `intervalle=-5,12` | Bornes du tracé en indices n. |

## Z → Inverse → Analyser pôles et zéros

- Pôles et zéros : listes séparées par des virgules, répétées selon la multiplicité. Ex. `0,0`, `2+2i,2-2i`, `1i,-1i`, `sqrt(2)/2+1i*sqrt(2)/2`. Une liste vide signifie aucun pôle ou zéro.
- Gain G : valeur exacte ou symbolique ; vide pour conserver G (cas générique non nul).
- Support et stabilité : facultatifs. Les bornes minimale et maximale de la RdC sont les modules des pôles ; laisser vide pour énumérer les régions compatibles. Préciser les conditions si l’ordre des rayons symboliques est indéterminé.
- Cocher les résultats souhaités : RdC/classification (par défaut), transfert, carte, réponse fréquentielle, réponse impulsionnelle, équation aux différences. Fe est facultative ; sans Fe, les points sont en rad/échantillon, sinon en Hz.
- Exemple TP5 5.24 / révision 8 : pôles `0,0`, zéros `1i,-1i`, gain `3`. Points `0,pi/2,pi` sans Fe. Cocher transfert et réponse fréquentielle pour la substitution directe, le module et la phase aux points choisis. La relation Fe/f₀ est indiquée pour les zéros sur le cercle unité si Fe n’est pas connue.

## Z → Fonction de transfert

| Avant le point-virgule | Après le point-virgule |
| --- | --- |
| Transformée de la sortie, par exemple `Y(z)=1/(1-q/2)`. | Transformée de l’entrée, par exemple `X(z)=1`. |

L’ordre des deux expressions est libre. `q` désigne `z^(-1)`.

## Z → Réalisation de filtre

| Avant le point-virgule | Après le point-virgule |
| --- | --- |
| Fonction de transfert rationnelle, par exemple `H(z)=1/(1-0.49*z^-2)`. Le préfixe `H(z)=` est facultatif. | `param=a=2` fixe un coefficient lorsque nécessaire. |

Coche au moins une forme dans l’interface parmi **Directe I**, **Directe II**, **Cascade** et **Parallèle**.
Les formes Cascade et Parallèle demandent des coefficients déterminés. La réalisation est causale et s’exprime en retards.

## Z → Équation aux différences

Pour les questions inverses, indiquer la sortie imposée après la récurrence. Deux exemples du TP5 5.18 figurent ci-dessous.

| Choix dans Calcul | Saisie |
| --- | --- |
| Trouver les conditions initiales | `y[n]=x[n]+y[n-2]/4; y[n]=(1/2)^n*u[n]; x[n]=0` |
| Trouver l’entrée x[n] | `y[n]=x[n]+y[n-2]/4; y[n]=(1/2)^n*u[n]; repos` |

La recherche des conditions initiales demande une entrée connue et les valeurs passées de y libres. La recherche de l’entrée demande le repos initial ou les valeurs initiales de y. Une entrée qui commencerait avant n = 0 est incompatible avec le passé indiqué.

Le mode **Équation ↔ H(z)** accepte une récurrence écrite, par exemple `y[n]=x[n]+y[n-2]/4`, ou une fonction de transfert, par exemple `H(z)=1/(1-z^-2/4)`. Il affiche la récurrence isolée en `y[n]` et la fonction de transfert au repos initial. Pour calculer la réponse temporelle, ajouter `; x[n]=delta[n]; repos` ou donner les conditions initiales `y[-k]`. Le passé de l’entrée peut être fourni avec `x[-k]`. Les indices passés de l’entrée omis valent zéro.

| Avant le point-virgule | Après le point-virgule |
| --- | --- |
| Récurrence avec `y[n]` et ses retards à gauche, excitation à droite. Ex. `y[n]+6*y[n-1]+8*y[n-2]=8*delta[n]`. | `y[-1]=5; y[-2]=2` pour les conditions initiales. Indique chaque valeur requise, même si elle vaut zéro. Ajoute `intervalle=0,12` pour choisir les indices du tracé. |

## Laplace → Directe

Pour une convolution, sépare les signaux par `@` avant le point-virgule. Ex. `(exp(-t)*u(t))@(exp(-2*t)*u(t))`.

| Après le point-virgule | Rôle |
| --- | --- |
| `support=causal` ou `support=t>=0` | Indique un support pour `t>=0`. |
| `support=anticausal` ou `support=t<=0` | Indique un support pour `t<=0`. |
| `condition=a>0` | Hypothèse de l’énoncé. Répète `condition=` au besoin. |
| `intervalle=-6,10` | Bornes du tracé temporel. |

Pour un signal bilatéral, indique le support dans l’expression. L’application calcule la RdC à partir du signal.

Par exemple, `exp(-a*abs(t)); condition=a>0` décrit un signal bilatéral et `exp(-a*t)*(u(t)-u(t-T)); condition=T>0` décrit une exponentielle tronquée.

## Laplace → Inverse

| Après le point-virgule | Rôle |
| --- | --- |
| `support=causal` ou `support=t>=0` | Indique un support pour `t>=0`. |
| `support=anticausal` ou `support=t<=0` | Indique un support pour `t<=0`. |
| `support=bilateral` | Sélectionne les branches bilatérales. |
| `rocMin=-1` | Borne gauche de la RdC sur Re(s). |
| `rocMax=2` | Borne droite de la RdC sur Re(s). |
| `condition=a>0` | Hypothèse de l’énoncé. Répète `condition=` au besoin. |
| `intervalle=-6,10` | Bornes du tracé temporel. |

Sans support ni bornes de RdC, l’application affiche toutes les branches possibles.

## Laplace → Réponse à une entrée

Avant le point-virgule, saisis la fonction de transfert, par exemple `H(s)=1/((s+2)*(s-2))`.

| Après le point-virgule | Rôle |
| --- | --- |
| `x(t)=u(t)` ou `X(s)=1/(s*(s-1))` | Entrée obligatoire, en temps ou sous forme de fraction rationnelle en `s`. Le préfixe `x(t)=` est facultatif et `X(s)=` identifie l’entrée en Laplace. |
| `support=causal`, `support=anticausal` ou `support=bilateral` | Support de la réponse impulsionnelle du système. |
| `rocMin=-2` | Borne gauche de la RdC de `H(s)` sur Re(s). |
| `rocMax=2` | Borne droite de la RdC de `H(s)` sur Re(s). |
| `stable` ou `instable` | Retient les RdC de `H(s)` compatibles avec la stabilité ou l’instabilité BIBO indiquée dans l’énoncé. |
| `supportX=causal`, `supportX=anticausal` ou `supportX=bilateral` | Support de l’entrée fournie sous la forme `X(s)`. |
| `rocMinX=0` | Borne gauche de la RdC de `X(s)` sur Re(s). |
| `rocMaxX=1` | Borne droite de la RdC de `X(s)` sur Re(s). |
| `condition=a>0` | Hypothèse de l’énoncé. Répète `condition=` au besoin. |
| `intervalle=-6,10` | Bornes du tracé temporel. |

## Laplace → Réponse à l’échelon

Avant le point-virgule, saisis la fonction de transfert, par exemple `H(s)=1/((s+2)*(s-2))`. L’application utilise automatiquement l’entrée `x(t)=u(t)`.

| Après le point-virgule | Rôle |
| --- | --- |
| `support=causal`, `support=anticausal` ou `support=bilateral` | Support de la réponse impulsionnelle du système. |
| `rocMin=-2` | Borne gauche de la RdC de `H(s)` sur Re(s). |
| `rocMax=2` | Borne droite de la RdC de `H(s)` sur Re(s). |
| `stable` ou `instable` | Retient les RdC de `H(s)` compatibles avec la stabilité ou l’instabilité BIBO indiquée dans l’énoncé. |
| `condition=a>0` | Hypothèse de l’énoncé. Répète `condition=` au besoin. |
| `intervalle=-6,10` | Bornes du tracé temporel. |

## Laplace → Équation différentielle

Avant le point-virgule, saisis l’équation linéaire à coefficients constants, par exemple `y''(t)+3*y'(t)+2*y(t)=1`. Utilise une apostrophe par ordre de dérivation.

| Après le point-virgule | Rôle |
| --- | --- |
| `y(0)=1` | Valeur initiale de `y` à droite de zéro. |
| `y'(0)=1` | Valeur initiale de la dérivée première à droite de zéro, requise dès l’ordre 2. |
| `condition=a>0` | Hypothèse de l’énoncé. Répète `condition=` au besoin. |
| `intervalle=0,10` | Bornes du tracé temporel. La borne de début doit être positive ou nulle. |

Pour une équation d’ordre N, indique toutes les valeurs de `y` et de ses dérivées jusqu’à l’ordre N − 1, même si elles valent zéro. Sépare chaque condition par un point-virgule. Tu peux aussi écrire `0+` à la place de `0`.
Le second membre est un signal temporel ordinaire à transformée rationnelle. La résolution utilise le domaine t ≥ 0.

## Laplace et Z → Schéma fonctionnel

Choisis **Dessiner le schéma**. Place une entrée X, une sortie Y et les blocs du système. Tire un fil d’un port de sortie (plein) vers un port d’entrée (creux). Une sortie peut alimenter plusieurs fils. Un double-clic sur un fil crée une jonction. Pour une soustraction, utilise un gain négatif dans la branche, par exemple `-4` ou `-2*(s+2)/k`.

| Dans l’éditeur | Exemple |
| --- | --- |
| **Gain** | `k`, `-1/2` ou `0.25`. |
| **Fonction de transfert** | `1/(s+3)` en Laplace ou `1/(1-z^(-1)/2)` en Z. Les expressions sont rationnelles dans la variable du domaine. |
| **Retard** | `z^(-1)`. Deux blocs en cascade donnent `z^(-2)`. |
| **Côté des ports** | Sur un gain de retour, choisis une entrée à droite et une sortie à gauche. |

Pour un bloc noté G₁(s) dont l’expression est inconnue, saisis `G1` et garde ce symbole dans la démarche. Double-clique sur un gain ou une fonction de transfert, ou sélectionne le bloc puis appuie sur F2. Valide la valeur avec Entrée ou **Appliquer**. **Démêler les fils** recalcule le tracé en conservant les positions des blocs. Sur un dessin dense, espace les blocs si des croisements subsistent.

Clique sur **Utiliser le schéma** pour revenir à AssistantMATLAB. Coche les résultats souhaités et clique sur **Résoudre**. Avec **Afficher les schémas équivalents**, les choix **Schéma réduit** et **Retour unitaire** ouvrent l’onglet **Réduction du schéma**. Le curseur part du dessin d’origine, montre les éléments modifiés en rouge et affiche les formules appliquées. La dernière vue montre le bloc équivalent ou le retour unitaire, selon la sélection. La fonction de transfert se copie depuis **Réponse**.

En Laplace, **Équation différentielle** donne l’équation au repos initial. Dans **Démarche**, lis la réduction, la relation entre Y(s) et X(s), le développement des polynômes et le passage aux dérivées. **Conditions de stabilité** classe les régions causales, anticausales et bilatérales. Dans **Symbole du gain à étudier**, écris le nom du paramètre, par exemple `k`, sans lui donner de valeur. Laisse le champ vide si le schéma ne contient qu’un seul paramètre. S’il en contient plusieurs, fixe les autres dans les blocs. Dans **Démarche**, les intervalles portent sur le paramètre et les inégalités en Re(s) décrivent la RdC. Dans **Pôles-zéros et RdC**, sélectionne un cas admissible pour afficher un exemple numérique. Le calcul d’intervalles exacts couvre les dénominateurs décomposables en facteurs réels d’ordre un ou deux et des frontières polynomiales jusqu’au quatrième degré. Il porte sur la stabilité entrée-sortie. L’application conserve un dessin par domaine pendant la session.

## Paramètres et tracés

| Après le point-virgule | Rôle |
| --- | --- |
| `param=a=2` | Remplace a dans le calcul, par exemple en Z, Laplace, réponse fréquentielle ou réalisation de filtre. En Fourier directe, utiliser une affectation simple comme `a=2`. |
| `trace=a=1/2` | Remplace a pour l’aperçu uniquement dans les parcours qui le prennent en charge. Ex. en Z directe, `a^(n-1)*u[n-1]; trace=a=1/2`. |
| `condition=a>0` | Déclare une hypothèse pour un calcul symbolique qui accepte les conditions. Répéter l’option pour plusieurs relations. |

Le bouton **Afficher les graphiques** commande le tracé. Utilise **Copier** pour reprendre le résultat, ou choisis la branche à copier si plusieurs RdC sont compatibles.

## Syntaxe de saisie

| Syntaxe | Rôle |
| --- | --- |
| `t`, `s`, `n`, `z` | Temps (s), variable de Laplace, indice discret et variable en Z. |
| `omega` ou `w`, `omega0`, `omegae`, `phi` | Écritures de ω, ω₀, ωₑ et φ. |
| `1i` | Unité imaginaire j. |
| `(…)` | Arguments de fonctions et regroupements, comme `cos(2*t)` et `1/(s+2)`. |
| `[…]` | Indices des signaux discrets en Z, comme `x[n]` et `y[n-1]`. |
| `rect(t-c,L)` ou `rect(omega-c,L)` | Rectangle de centre `c` et de largeur totale `L`. |
| `trian(t-c,L)` ou `trian(omega-c,L)` | Triangle de centre `c` et de largeur totale `L`. |
| `sinc(t)` ou `sinc(B*t)` | Sinus cardinal. `B` règle l’échelle. |
| `exp(-a*t)` | Exponentielle. |
| `cos(b*t+phi)` ou `sin(b*t+phi)` | Cosinus ou sinus. `b` donne la pulsation et `phi` la phase. |
| `abs(t)`, `abs(n)` ou `abs(X)` | Valeur absolue ou module. |
| `u(t-c)`, `u(-t)`, `u[n]`, `u[-n-1]` | Échelons continus et discrets. |
| `delta(t-T)` ou `delta[n-2]` | Impulsion à `t=T` ou à `n=2`. |
| `@` entre deux signaux ou suites | Convolution dans les transformées directes de Fourier, Laplace et Z. |
| `diff(x(t),t,1)` | Dérivée en Fourier. Le dernier argument donne l’ordre. |
| `y'(t)`, `y''(t), etc...` | Dérivées dans l’équation différentielle de Laplace. |
