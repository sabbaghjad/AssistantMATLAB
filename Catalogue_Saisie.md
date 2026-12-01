# Catalogue de saisie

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

| Après le point-virgule | Rôle |
| --- | --- |
| `X(omega)=…` ou `X(w)=…` | Spectre de référence pour une opération sur `x(t)`. |
| `a=-2,b=-1,c=5` | Transforme un motif en (a·x(bt+c)). Les trois valeurs se saisissent ensemble. |
| `T=11` | Période de répétition du motif. |
| `nb=3` | Nombre de périodes à afficher. Utiliser avec `T`. |
| `n=-1,0,1` | Indices des copies à tracer. Utiliser avec `T`. |
| `intervalle=-5,5` | Bornes du tracé temporel pour les formes qui l’acceptent. |

## Fourier → Inverse

| Saisie | Après le point-virgule |
| --- | --- |
| Spectre seul ou préfixé par `X(omega)=`. Le spectre compatible copié depuis Directe peut être collé tel quel. | Aucune option. |

## Fourier → Énergie

| Calcul | Exemple de saisie | Après le point-virgule |
| --- | --- | --- |
| Densité spectrale | `exp(-2*t)*(u(t)-u(t-1))` | Aucune option. |
| Parseval | `sinc(t)` | Aucune option. |
| L’un ou l’autre à partir d’un spectre | `X(omega)=rect(omega,2)` | Aucune option. |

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

| Après le point-virgule | Rôle |
| --- | --- |
| `support=causal` ou `support=n>=0` | Indique un support à partir de n = 0. |
| `support=anticausal` ou `support=n<0` | Indique un support pour n < 0. |
| `condition=abs(a)<1` | Hypothèse de l’énoncé. Répéter `condition=` au besoin. |
| `intervalle=-5,12` | Bornes du tracé en indices n. |

## Z → Inverse

Avec **Réponse à l’échelon**, saisis `H(z)=…` ou la fraction seule. Si tu as déjà calculé la transformée de la réponse à l’échelon, indique `S(z)=…`.

| Après le point-virgule | Rôle |
| --- | --- |
| `support=causal` ou `support=n>=0` | Sélectionne la suite causale. |
| `support=anticausal` ou `support=n<0` | Sélectionne la suite anticausale. |
| `support=bilateral` | Sélectionne les branches bilatérales. |
| `rocMin=1/2` | Rayon intérieur exact de la RdC. |
| `rocMax=2` | Rayon extérieur exact de la RdC. |
| `condition=abs(a)<1` | Hypothèse de l’énoncé. Répéter `condition=` au besoin. |
| `intervalle=-5,12` | Bornes du tracé en indices n. |

## Z → Fonction de transfert

| Avant le point-virgule | Après le point-virgule |
| --- | --- |
| Transformée de la sortie, par exemple `Y(z)=1/(1-q/2)`. | Transformée de l’entrée, par exemple `X(z)=1`. |

L’ordre des deux expressions est libre. `q` désigne `z^(-1)`.

## Z → Réalisation de filtre

| Avant le point-virgule | Après le point-virgule |
| --- | --- |
| Fonction de transfert rationnelle, par exemple `H(z)=1/(1-0.49*q^2)`, avec `q=z^(-1)`. Le préfixe `H(z)=` est facultatif. | Aucune option. |

Coche au moins une forme dans l’interface parmi **Directe I**, **Directe II**, **Cascade** et **Parallèle**.

## Z → Équation aux différences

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
