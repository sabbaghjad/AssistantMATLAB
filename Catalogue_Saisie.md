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
| Pour la restitution, colle le spectre copié depuis Échantillonnage et ajoute `*rect(omega,omegae)`. Renseigne `omegae` dans Échantillonnage ou indique la largeur du filtre directement, par exemple `*rect(omega,4*omega0)`. | Aucune option. |

## Fourier → Énergie

| Calcul | Exemple de saisie | Après le point-virgule |
| --- | --- | --- |
| Densité spectrale | `exp(-2*t)*(u(t)-u(t-1))` | Aucune option. |
| Parseval | `sinc(t)` | Aucune option. |
| L’un ou l’autre à partir d’un spectre | `X(omega)=rect(omega,2)` | Aucune option. |

## Fourier → Échantillonnage

| Avant le point-virgule | Après le point-virgule |
| --- | --- |
| Signal `x(t)` dans une forme reconnue ou spectre `X(w)` (ou `X(omega)`). | `omegae=8` ou `omegae=4*omega0` est facultatif pour les deux entrées. Sans option, la réponse garde (T_e) symbolique. Si des valeurs manquent, un croquis affiche les répliques avec des repères symboliques. |

## Fourier → Comparer les spectres

| Avant le premier point-virgule | Après chaque point-virgule |
| --- | --- |
| Un spectre saisi ou copié depuis **Directe** ou **Échantillonnage**. | Colle le spectre suivant. Un graphique par spectre, dans l’ordre de saisie. |

Les spectres symboliques donnent un croquis.
