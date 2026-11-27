function C=catalogueLaplace
% Chapitre 6, tables 1 et 2. Colonnes : nom, temps, transformée, RdC.
rows={
'linearite','Linéarité','ax_1(t)+bx_2(t)','aX_1(s)+bX_2(s)','R''\supseteq R_1\cap R_2'
'decalage','Décalage','x(t-t_0)','e^{-st_0}X(s)','R''=R'
'modulation','Modulation','e^{s_0t}x(t)','X(s-s_0)','R''=R+\Re\{s_0\}'
'compression','Compression','x(at)','\frac{1}{|a|}X\left(\frac{s}{a}\right)','R''=aR'
'inversion','Inversion','x(-t)','X(-s)','R''=-R'
'derivee','Dérivée','x''(t)','sX(s)','R''\supseteq R'
'ponderee','Dérivée','-tx(t)','X''(s)','R''=R'
'integration','Intégration','\int_{-\infty}^{t}x(\tau)\,d\tau','\frac{X(s)}{s}','R''\supseteq R\cap\{\Re(s)>0\}'
'convolution','Convolution','x_1(t)\circledast x_2(t)','X_1(s)X_2(s)','R''\supseteq R_1\cap R_2'
'dirac','Dirac','\delta(t)','1','\forall s'
'echelon','Échelon','u(t)','\frac{1}{s}','\Re(s)>0'
'echelonG','Échelon','-u(-t)','\frac{1}{s}','\Re(s)<0'
'exponentielle','Exponentielle','e^{-at}u(t)','\frac{1}{s+a}','\Re(s)>-a'
'exponentielleG','Exponentielle','-e^{-at}u(-t)','\frac{1}{s+a}','\Re(s)<-a'
'exponentielleP','Exponentielle pondérée','te^{-at}u(t)','\frac{1}{(s+a)^2}','\Re(s)>-a'
'sinus','Sinus causal','\sin(\omega_0t)u(t)','\frac{\omega_0}{s^2+\omega_0^2}','\Re(s)>0'
'cosinus','Cosinus causal','\cos(\omega_0t)u(t)','\frac{s}{s^2+\omega_0^2}','\Re(s)>0'
'sinusA','Sinus amorti','e^{-at}\sin(\omega_0t)u(t)','\frac{\omega_0}{(s+a)^2+\omega_0^2}','\Re(s)>-a'
'cosinusA','Cosinus amorti','e^{-at}\cos(\omega_0t)u(t)','\frac{s+a}{(s+a)^2+\omega_0^2}','\Re(s)>-a'};
C=cell2struct(rows,{'id','titre','temps','transformee','rdc'},2);
end
