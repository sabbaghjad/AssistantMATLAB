function C=catalogueZ
% 2-TableTZ.pdf, p. 1. Colonnes Propriété, Domaine du temps, Transformée, RdC.
persistent catalogue
if ~isempty(catalogue), C=catalogue; return; end
D='1-2(\cos\Omega_0)z^{-1}+z^{-2}';
Dr='1-2r(\cos\Omega_0)z^{-1}+r^2z^{-2}';
E='\frac{1}{1-az^{-1}}';
U='\frac{1}{1-z^{-1}}';
rows={
'Linéarité','ax_1[n]+bx_2[n]','aX_1(z)+bX_2(z)','R''\supset R_1\cap R_2'
'Décalage','x[n-n_0]','z^{-n_0}X(z)','R''\supset R\cap\,0<|z|<\infty'
'Modulation','z_0^nx[n]','X(z/z_0)','R''=|z_0|R'
'Modulation','e^{j\Omega_0 n}x[n]','X(ze^{-j\Omega_0})','R''=R'
'Changement d’échelle','x\left[\frac{n}{k}\right]','X(z^k)','R''=R^{1/k}'
'Inversion','x[-n]','X(1/z)','R''=1/R'
'Dérivé','nx[n]','-z\frac{dX(z)}{dz}','R''=R'
'Convolution','x_1[n]\otimes x_2[n]','X_1(z)\,X_2(z)','R''\supset R_1\cap R_2'
'Accumulation','\sum_{k=-\infty}^{n}x[k]',['X(z)' U],'R''\supset R\cap |z|>1'
'Dirac','\delta[n]','1','\forall\,z'
'Dirac','\delta[n-n_0],\,n_0>0','z^{-n_0}','|z|>0'
'Dirac','\delta[n+n_0],\,n_0>0','z^{n_0}','|z|<\infty'
'Échelon','u[n]',U,'|z|>1'
'Échelon','-u[-n-1]',U,'|z|<1'
'Exponentielle','a^nu[n]',E,'|z|>|a|'
'Exponentielle','-a^nu[-n-1]',E,'|z|<|a|'
'Exponentielle pondérée','(n+1)a^nu[n]','\frac{1}{(1-az^{-1})^2}','|z|>|a|'
'Sinus causal','\sin(\Omega_0 n)u[n]',['\frac{(\sin\Omega_0)z^{-1}}{' D '}'],'|z|>1'
'Cosinus causal','\cos(\Omega_0 n)u[n]',['\frac{1-(\cos\Omega_0)z^{-1}}{' D '}'],'|z|>1'
'Sinus amorti','r^n(\sin\Omega_0 n)u[n]',['\frac{r(\sin\Omega_0)z^{-1}}{' Dr '}'],'|z|>r'
'Cosinus amorti','r^n(\cos\Omega_0 n)u[n]',['\frac{1-r(\cos\Omega_0)z^{-1}}{' Dr '}'],'|z|>r'};
C=cell2struct(rows,{'titre','temps','transformee','rdc'},2);
for k=1:numel(C)
    C(k).table='Transformée en Z : propriétés';
    if k>9, C(k).table='Transformée en Z : exemples'; end
    C(k).paire=[C(k).temps '\longleftrightarrow ' C(k).transformee ',\quad ' C(k).rdc];
end
catalogue=C;
end
