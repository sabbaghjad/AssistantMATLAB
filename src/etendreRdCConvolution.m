function bounds=etendreRdCConvolution(common,poles,domain)
% L’intersection fixe le côté de chaque pôle restant après simplification.
bounds=common;
left=isAlways(poles<=common(1),'Unknown','false');
right=isAlways(poles>=common(2),'Unknown','false');
if all(left | right)
    bounds=[max([domain(1) reshape(poles(left),1,[])]), ...
        min([domain(2) reshape(poles(right),1,[])])];
end
end
