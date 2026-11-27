function text=texteCalcul(value)
% Même règle pour les nombres qui figurent dans une phrase ou un menu.
[shown,rounded]=latexCalcul(value);
if rounded || isempty(symvar(value))
    text=notationCours(shown);
    text=regexprep(text,'\\frac\{(-?\d+)\}\{(\d+)\}','$1/$2');
    text=strrep(text,'{,}',',');
    text=strrep(text,'\times ','×');
    text=strrep(text,'\,','');
    text=erase(text,{'{','}'});
else
    text=char(value);
end
end
