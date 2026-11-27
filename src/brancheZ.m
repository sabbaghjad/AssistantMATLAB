function B=brancheZ(lo,hi,zero,infini)
lo=simplify(lo); hi=simplify(hi);
[shownLo,loRounded]=latexCalcul(lo);
[shownHi,hiRounded]=latexCalcul(hi);
rounded=false;
if isequal(lo,sym(0)) && zero
    if isequal(hi,sym(inf)) && infini
        label='\forall\,z'; displayLabel=label;
    else
        label=['|z|<' latex(hi)];
        displayLabel=['|z|<' shownHi]; rounded=hiRounded;
    end
elseif isequal(hi,sym(inf)) && infini
    label=['|z|>' latex(lo)];
    displayLabel=['|z|>' shownLo]; rounded=loRounded;
else
    label=[latex(lo) '<|z|<' latex(hi)];
    displayLabel=[shownLo '<|z|<' shownHi]; rounded=loRounded || hiRounded;
end
bounds=[]; if isempty(symvar([lo hi])), bounds=double([lo hi]); end
if rounded
    ambiguous=~isempty(bounds) && (any(bounds~=1 & round(bounds,4)==1) || ...
        round(bounds(1),4)==round(bounds(2),4));
    if ambiguous
        displayLabel=[displayLabel '\quad(\mathrm{exact}\ ' label ')'];
    else
        displayLabel=[displayLabel '\quad(\mathrm{bornes\ arrondies})'];
    end
end
B=struct('label',label,'displayLabel',displayLabel, ...
    'bounds',bounds,'limits',[lo hi], ...
    'includesZero',zero && isequal(lo,sym(0)), ...
    'includesInfinity',infini && isequal(hi,sym(inf)), ...
    'formula','','copy','','sample',[]);
end
