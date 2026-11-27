function pair=paireCardinale(raw,known)
% Paire commune à la transformée directe et à l'échantillonnage.
source=regexprep(char(raw),'\s+','');
source=regexprep(source,'^[xy]\(t\)=','');
factor='(?:[A-Za-z]\w*|\d+(?:\.\d+)?|\d+/\d+)';
pattern=['^(?<gain>(?:' factor '\*)?)sinc\((?<scale>(?:' factor '\*)?)t\)(?:\^2)?$'];
match=regexp(source,pattern,'names','once','ignorecase');
pair=[];
if isempty(match), return; end

A=sym(1); B=sym(1);
if ~isempty(match.gain), A=expressionRationnelleZ(match.gain(1:end-1)); end
if ~isempty(match.scale), B=expressionRationnelleZ(match.scale(1:end-1)); end
for k=1:numel(known)
    assignment=strtrim(split(string(known{k}),'='));
    if numel(assignment)~=2 || isempty(regexp(assignment(1),'^[A-Za-z]\w*$','once')) || ...
            ismember(assignment(1),["t","omega","w","i","j","pi"])
        error('Indiquer les valeurs avec la syntaxe ; a=2.');
    end
    value=expressionRationnelleZ(assignment(2));
    if ~isempty(symvar(value)) || ~isreal(double(value)) || ~isfinite(double(value))
        error('Saisir une valeur réelle finie.');
    end
    A=subs(A,sym(assignment(1)),value);
    B=subs(B,sym(assignment(1)),value);
end
if isAlways(B<=0,'Unknown','false')
    error('Le sinus cardinal doit avoir une échelle strictement positive.');
end

squared=endsWith(source,'^2');
b=latexCalcul(B);
gain=simplify(A*sym(pi)/B);
shape='rect'; notation='\Pi'; width=2*B;
rows=etapeCalcul('Sinc',{paireFourier('Sinc')}, ...
    {['A=' latexCalcul(A) ',\quad B=' b ',\quad B>0']}, ...
    {['P(\omega)=\frac{\pi}{' b '}\Pi_{' latexCalcul(2*B) '}(\omega)']});
if squared
    shape='trian'; notation='\Lambda'; width=4*B;
    rows=[rows etapeCalcul('Multiplication',{paireFourier('Multiplication')},{}, ...
        {'X(\omega)=\frac{A}{2\pi}(P\circledast P)(\omega)', ...
         '\Pi_{2B}\circledast\Pi_{2B}=2B\Lambda_{4B}'})];
end
formula=['X(\omega)=' latexCalcul(gain) '\,' notation '_{' latexCalcul(width) '}(\omega)'];
rows{end+1}={'eq',formula};
spectrum=[char(gain) '*' shape '(omega,' char(width) ')'];
pair=struct('A',A,'B',B,'squared',squared,'rows',{rows},'formula',formula,'spectrum',spectrum);
end
