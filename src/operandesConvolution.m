function operands=operandesConvolution(raw)
% Séparer les signaux entiers sans couper une expression entre parenthèses.
raw=strtrim(raw);
depth=cumsum(double(raw=='(')-double(raw==')'));
assert(~isempty(depth) && depth(end)==0 && all(depth>=0), ...
    'Vérifier les parenthèses de la convolution.');
while startsWith(raw,'(') && endsWith(raw,')') && all(depth(1:end-1)>0)
    raw=strtrim(raw(2:end-1));
    depth=cumsum(double(raw=='(')-double(raw==')'));
end
assert(all(depth(raw=='@')==0), ...
    'Saisir la convolution à l’extérieur des parenthèses, par exemple (signal 1)@(signal 2).');
operands=strtrim(strsplit(raw,'@','CollapseDelimiters',false));
assert(all(~cellfun(@isempty,operands)),'Indiquer un signal de chaque côté de @.');
end
