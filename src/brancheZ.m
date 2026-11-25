function B=brancheZ(lo,hi,zero,infini)
if isequal(lo,sym(0)) && zero
    if isequal(hi,sym(inf)) && infini, label='\forall\,z';
    else, label=['|z|<' latex(hi)]; end
elseif isequal(hi,sym(inf)) && infini
    label=['|z|>' latex(lo)];
else
    label=[latex(lo) '<|z|<' latex(hi)];
end
bounds=[]; if isempty(symvar([lo hi])), bounds=double([lo hi]); end
B=struct('label',label,'bounds',bounds,'limits',[lo hi], ...
    'includesZero',zero && isequal(lo,sym(0)), ...
    'includesInfinity',infini && isequal(hi,sym(inf)), ...
    'formula','','copy','','sample',[]);
end
