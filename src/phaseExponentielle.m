function value=phaseExponentielle(coefficient,variable)
if coefficient==0, value='1'; return; end
prefix=''; if coefficient<0, prefix='-'; end
factor=strtrim(latexCalcul(abs(coefficient)));
if abs(coefficient)==1, factor=''; end
if isempty(variable) && isempty(factor), factor='1'; end
value=['e^{' prefix 'j' factor variable '}'];
end
