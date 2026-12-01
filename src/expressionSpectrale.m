function X=expressionSpectrale(input,variable,parameters,domain)
% Syntaxe de saisie des fenêtres et substitutions symboliques.
if nargin<4, domain='omega'; end
input=char(input);
if strcmp(domain,'omega')
    input=regexprep(input,'\<w\>','omega');
else
    input=regexprep(input,'\<(?:u|echelon)\(','heaviside(');
end
input=regexprep(input,'\<(?:rect|rectangle)\s*\(([^,]+),([^(),]+)\)', ...
    '(heaviside(($1)+($2)/2)-heaviside(($1)-($2)/2))');
input=regexprep(input,'\<(?:trian|triangle)\s*\(([^,]+),([^(),]+)\)', ...
    '((1-2*abs($1)/($2)+abs(1-2*abs($1)/($2)))/2)');
input=regexprep(input,'\<sinc\(([^()]+)\)','(sin($1)/($1))');
input=regexprep(input,'\<delta\(','dirac(');
X=subs(expressionRationnelleZ(input),sym(domain),variable);
for parameter=parameters
    parts=strtrim(split(string(parameter{1}),'='));
    if numel(parts)~=2 || isempty(regexp(parts(1),'^[A-Za-z]\w*$','once')) || ismember(parts(1),["w","omega","t","i","j","pi"])
        error('Paramètre attendu sous la forme a=2.');
    end
    X=subs(X,sym(char(parts(1))),expressionRationnelleZ(parts(2)));
end
if strcmp(domain,'omega') && has(X,sym('t')), error('Définir le spectre X en fonction de w.'); end
end
