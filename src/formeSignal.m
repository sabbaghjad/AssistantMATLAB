function term=formeSignal(shape,L,R,A)
% Convertir les coordonnées du dessin vers la saisie Fourier.
if any(~isfinite([L R A])), error('Entrer des coordonnées finies.'); end
if ismember(shape,{'Rectangle','Triangle','Pente'}) && R<=L
    error('La fin doit être après le début.');
end
switch shape
    case {'Rectangle','Triangle'}
        name='rect'; if strcmp(shape,'Triangle'), name='trian'; end
        term=sprintf('%.15g*%s(t%+.15g,%.15g)',A,name,-mean([L R]),R-L);
    case 'Échelon', term=sprintf('%.15g*u(t%+.15g)',A,-L);
    case 'Dirac', term=sprintf('%.15g*delta(t%+.15g)',A,-L);
    case 'Pente', term=sprintf('%.15g*pente(t,%.15g,%.15g)',A,L,R);
end
end
