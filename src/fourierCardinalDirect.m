function spectrum=fourierCardinalDirect(raw)
% Relire une somme de sinus cardinaux telle que la copie de Fourier inverse.
if nargin==0
    error('AssistantMATLAB:ExpressionManquante', ...
        'Pour ouvrir l’application, exécute AssistantMATLAB dans la fenêtre de commande. Cette fonction attend une expression, par exemple fourierCardinalDirect(''(1)*sinc((2)*t)'').');
end
spectrum='';
src=regexprep(char(raw),'\s+','');
src=regexprep(src,'^[xy]\(t\)=','');
scalar='(?:[^()]|\([^()]*\))+';
terms=regexp(src,['\+(?=\(' scalar '\)\*sinc\()'],'split');
pieces=cell(size(terms));
for idx=1:numel(terms)
    term=terms{idx};
    center='0';
    [start,phase]=regexp(term,['\*exp\(1i\*\((' scalar ')\)\*t\)$'],'start','tokens','once');
    if ~isempty(start)
        center=phase{1};
        term=term(1:start-1);
    end
    squared=endsWith(term,'^2');
    if squared, term=term(1:end-2); end
    m=regexp(term,['^\((?<gain>' scalar ')\)\*sinc\(\((?<rate>' scalar ')\)\*t\)$'],'names','once');
    if isempty(m), return; end
    A=expressionRationnelleZ(m.gain); B=abs(expressionRationnelleZ(m.rate));
    if isAlways(B==0,'Unknown','false'), return; end
    if ~squared
        shape='rect'; width=2*B;
    else
        shape='trian'; width=4*B;
    end
    pieces{idx}=sprintf('(%s)*%s(w-(%s),%s)',char(A*sym(pi)/B),shape,center,char(width));
end
spectrum=strjoin(pieces,'+');
end
