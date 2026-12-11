function formula=fractionZParPuissances(X,variable,negativePowers,exact)
if nargin<4, exact=false; end
[num,den]=numden(simplifyFraction(X));
numerator=coeffs(num,variable,'All');
denominator=coeffs(den,variable,'All');
if negativePowers
    numerator=fliplr(numerator);
    denominator=fliplr(denominator);
end
scale=denominator(1);
if isAlways(scale~=0,'Unknown','false')
    numerator=numerator/scale;
    denominator=denominator/scale;
    if exact
        numerator=simplify(numerator); denominator=simplify(denominator);
    end
end
top=polynomeZ(numerator,negativePowers,exact);
bottom=polynomeZ(denominator,negativePowers,exact);
formula=['\frac{' top '}{' bottom '}'];
if strcmp(bottom,'1'), formula=top; end
end

function formula=polynomeZ(values,negativePowers,exact)
formula='';
for k=1:numel(values)
    value=values(k);
    if isAlways(value==0,'Unknown','false'), continue; end
    sign='+';
    if isAlways(imag(value)==0 & real(value)<0,'Unknown','false')
        value=-value;
        sign='-';
    end
    if isempty(formula) && strcmp(sign,'+'), sign=''; end
    power=numel(values)-k;
    if negativePowers, power=1-k; end
    if exact
        factor=latex(value);
    else
        factor=latexCalcul(value);
    end
    if ~exact && isempty(symvar(value)) && isAlways(imag(value)==0,'Unknown','false') && isfinite(double(value))
        decimal=regexprep(sprintf('%.4f',double(value)),'\.?0+$','');
        if isAlways(str2sym(decimal)==value,'Unknown','false')
            factor=strrep(decimal,'.','{,}');
        end
    end
    if ~isempty(regexp(factor,'[+-]','once')), factor=['\left(' factor '\right)']; end
    if power~=0
        if isequal(value,sym(1)), factor=''; end
        if power==1, factor=[factor 'z'];
        else, factor=[factor sprintf('z^{%d}',power)]; end
    end
    formula=[formula sign factor];
end
if isempty(formula), formula='0'; end
end
