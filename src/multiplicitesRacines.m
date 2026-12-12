function [roots,multiplicity]=multiplicitesRacines(values)
% Grouper des racines déjà connues sans résoudre de polynôme.
roots=reshape(sym([]),1,0); multiplicity=[];
for value=reshape(values,1,[])
    index=[];
    if ~isempty(roots), index=find(isAlways(roots==value,'Unknown','false'),1); end
    if isempty(index)
        roots(end+1)=value; multiplicity(end+1)=1;
    else
        multiplicity(index)=multiplicity(index)+1;
    end
end
end
