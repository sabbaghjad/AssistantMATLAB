function [formula,name]=latexSaisieZ(entered,defaultName)
% Composer la saisie sans simplifier ni réordonner ses termes.
entered=regexprep(entered,'\s+','');
label=regexp(entered,'^([XHYS]\(z\))=','tokens','once');
if isempty(label)
    name=[defaultName '(z)'];
else
    name=label{1};
    entered=entered(numel(name)+2:end);
end
formula=expressionLatex(entered);
end

function formula=expressionLatex(expression)
depth=cumsum((expression=='(')-(expression==')'));
division=find(expression=='/' & depth==0);
if isscalar(division)
    [num,validNum]=fractionPart(expression(1:division-1));
    [den,validDen]=fractionPart(expression(division+1:end));
    if validNum && validDen
        formula=['\frac{' expressionLatex(num) '}{' expressionLatex(den) '}'];
        return
    end
end

formula='';
k=1;
while k<=numel(expression)
    ch=expression(k);
    if ch=='^' && k<numel(expression)
        suffix=expression(k+1:end);
        if suffix(1)=='('
            close=find(depth(k+1:end)==depth(k),1);
            if ~isempty(close)
                formula=[formula '^{' expressionLatex(suffix(2:close-1)) '}']; %#ok<AGROW>
                k=k+close+1;
                continue
            end
        else
            exponent=regexp(suffix,'^[+−-]?(?:[0-9]+(?:\.[0-9]+)?|[A-Za-z]\w*)','match','once');
            if ~isempty(exponent)
                formula=[formula '^{' expressionLatex(exponent) '}']; %#ok<AGROW>
                k=k+numel(exponent)+1;
                continue
            end
        end
    end
    formula=[formula replace(ch,{'*','×','·','−','π','_','^','\','{','}'}, ...
        {'\,','\times ','\cdot ','-','\pi ','\_','\^{}','\backslash ','\{','\}'})]; %#ok<AGROW>
    k=k+1;
end
end

function [part,valid]=fractionPart(part)
depth=cumsum((part=='(')-(part==')'));
outerGroup=~isempty(part) && part(1)=='(' && isequal(find(depth==0,1),numel(part));
if outerGroup
    part=part(2:end-1);
end
% A top-level sum or product must stay outside the fraction bar.
valid=outerGroup || ~isempty(regexp(part,'^(?:[+−-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?|[A-Za-z]\w*)$','once'));
end
