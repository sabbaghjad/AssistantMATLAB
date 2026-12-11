function [ok,c,h]=fourierRaiesSimples(A,w)
    c=sym([]); h=sym([]); ok=false;
    if isequal(A,sym(0)), ok=true; return; end
    A=expand(A,'ArithmeticOnly',true); terms=children(A);
    if isempty(terms) || ~isequal(sum([terms{:}]),A), terms={A}; end
    for k=1:numel(terms)
        item=terms{k}; d=findSymType(item,'dirac');
        if numel(d)~=1, return; end
        a=children(d);
        if numel(a)==2 && isequal(a{1},sym(0)), a=a(2); end
        if numel(a)~=1, return; end
        slope=diff(a{1},w);
        if has(slope,w)||isequal(slope,sym(0)), return; end
        center=-subs(a{1},w,0)/slope;
        weight=subs(item,d,1); if ~isequal(item,weight*d), return; end
        if has(weight,w)
            if ~isempty(findSymType(weight,'heaviside')) || ~isempty(findSymType(weight,'dirac')), return; end
            weight=subs(weight,w,center);
            if isempty(symvar(weight))
                if ~isfinite(double(weight)), return; end
            elseif ~isAlways(abs(weight)<Inf,'Unknown','false')
                return
            end
        end
        weight=weight/abs(slope);
        index=[];
        for m=1:numel(c), if isequal(c(m),center), index=m; break; end, end
        if isempty(index), c(end+1)=center; h(end+1)=weight;
        else, h(index)=h(index)+weight; end
    end
    ok=true;
end
