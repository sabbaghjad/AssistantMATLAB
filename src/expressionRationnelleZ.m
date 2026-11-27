function expression=expressionRationnelleZ(raw)
% Les décimales des exercices représentent des rapports exacts.
raw=char(raw);
[first,last,tokens]=regexp(raw,'(?<![\w.])(\d*)\.(\d+)([eE][+-]?\d+)?','start','end','tokens');
for i=numel(first):-1:1
    parts=tokens{i};
    digits=[parts{1} parts{2}];
    exponent=-numel(parts{2});
    if numel(parts)==3 && ~isempty(parts{3}), exponent=exponent+str2double(parts{3}(2:end)); end
    raw=[raw(1:first(i)-1) '(' digits '*10^(' num2str(exponent) '))' raw(last(i)+1:end)];
end
raw=regexprep(raw,'\<[ij]\>','1i');
expression=str2sym(raw);
end
