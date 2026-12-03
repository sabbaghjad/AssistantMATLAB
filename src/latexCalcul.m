function [text,rounded]=latexCalcul(expression)
% Formater une expression symbolique sans modifier sa valeur de calcul.
if ~isa(expression,'sym'), expression=sym(expression); end
% Une fraction exacte a le même rendu dans toutes les hypothèses.
persistent rationalText
cacheKey='';
if isscalar(expression) && ismember(symType(expression),{'integer','rational'})
    cacheKey=char(expression);
    if isempty(rationalText), rationalText=containers.Map('KeyType','char','ValueType','any'); end
    if isKey(rationalText,cacheKey)
        cached=rationalText(cacheKey);
        text=cached{1}; rounded=cached{2};
        return
    end
end
markers={};
decimals={};
names=arrayfun(@char,symvar(expression),'UniformOutput',false);
if isscalar(expression)
    shown=render(expression);
else
    shown=expression;
    for k=1:numel(expression)
        shown(k)=render(expression(k));
    end
end
text=latex(shown);
for k=numel(markers):-1:1
    text=strrep(text,markers{k},decimals{k});
end
rounded=~isempty(markers);
if ~isempty(cacheKey)
    if rationalText.Count>=256, remove(rationalText,keys(rationalText)); end
    rationalText(cacheKey)={text,rounded};
end

    function out=render(value)
        out=value;
        type=symType(value);
        if ismember(type,{'integer','variable','constant'}), return; end
        if isempty(symvar(value))
            if isSymType(value,'exp'), return; end
            if ~contientConstanteNommee(value)
                try
                    numeric=double(value);
                catch
                    return
                end
                if ~isscalar(numeric) || ~isfinite(numeric), return; end
                if isreal(numeric)
                    out=renderReal(value,numeric);
                else
                    re=renderReal(real(value),real(numeric));
                    im=renderReal(imag(value),imag(numeric));
                    out=re+sym(1i)*im;
                end
                return
            end
        end
        args=reshape(children(value),1,[]);
        if isempty(args) || (isscalar(args) && isequal(args{1},value)), return; end
        isSum=isSymType(value,'plus'); isProduct=isSymType(value,'times');
        if isSum || isProduct
            constant=cellfun(@(x) isempty(symvar(x)) && ~contientConstanteNommee(x),args);
            if any(constant)
                if isSum, combined=sum([args{constant}]); else, combined=prod([args{constant}]); end
                args=[args(~constant) {combined}];
            end
        end
        shownArgs=cellfun(@render,args,'UniformOutput',false);
        if isequal(args,shownArgs), return; end
        if isSum
            out=sum([shownArgs{:}]);
        elseif isProduct
            out=prod([shownArgs{:}]);
        else
            changed=~cellfun(@isequal,args,shownArgs);
            out=subs(value,[args{changed}],[shownArgs{changed}]);
        end
    end

    function out=renderReal(value,numeric)
        out=value;
        if numeric==0 || isSymType(value,'integer'), return; end
        if isSymType(value,'vpareal')
            % Une décimale saisie comme 0.5 représente ici la fraction exacte 1/2.
            literal=char(value);
            if ~isempty(regexp(literal,'^[+-]?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?$','once'))
                value=expressionRationnelleZ(literal);
            end
        end
        if isSymType(value,'integer')
            out=value;
            return
        end
        if isSymType(value,'rational')
            [p,q]=numden(value);
            if abs(double(p))<=100 && double(q)<=100
                out=value;
                return
            end
        end
        index=numel(markers)+1;
        name=sprintf('appRoundedCoefficient%d',index);
        while any(strcmp(names,name)), name=[name 'x']; end
        placeholder=sym(name);
        markers{index}=latex(placeholder);
        decimals{index}=['\appDecimal{' formatReal(abs(numeric)) '}'];
        out=sign(numeric)*placeholder;
    end
end

function found=contientConstanteNommee(value)
% Le type « constant » de symType distingue pi des expressions comme sqrt(41).
type=symType(value);
found=strcmp(type,'constant') || isSymType(value,'exp');
if found || ~strcmp(type,'expression'), return; end
args=children(value);
if isscalar(args) && isequal(args{1},value), return; end
found=any(cellfun(@contientConstanteNommee,args));
end

function text=formatReal(value)
if abs(value)<0.00005 || abs(value)>=1e8
    parts=strsplit(sprintf('%.4e',value),'e');
    text=[trimDecimals(parts{1}) '\times 10^{' num2str(str2double(parts{2})) '}'];
else
    text=trimDecimals(sprintf('%.4f',value));
end
end

function text=trimDecimals(text)
text=regexprep(regexprep(text,'0+$',''),'\.$','');
text=strrep(text,'.','{,}');
end
