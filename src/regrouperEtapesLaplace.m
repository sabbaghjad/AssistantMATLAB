function rows=regrouperEtapesLaplace(steps)
% Réutiliser une même paire pour les contributions voisines.
rows={};
title=[]; pair=[];
for k=1:numel(steps)
    row=steps{k};
    if isempty(row), continue; end
    if strcmp(row{1},'title') && k<numel(steps)
        next=steps{k+1};
        if isequal(title,row) && isequal(pair,next)
            steps{k+1}={};
            continue
        end
        title=row;
        pair=next;
    end
    rows{end+1}=row; %#ok<AGROW>
end
end
