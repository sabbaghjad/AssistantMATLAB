function [label,selector,low,high]=etiquetteRegionLaplace(bounds)
lo=bounds(1); hi=bounds(2);
left=isequal(lo,-sym(inf)); right=isequal(hi,sym(inf));
sigma='\Re(s)';
[low,lowRounded]=borneAffichee(lo); [high,highRounded]=borneAffichee(hi);
if ~isempty(symvar(bounds)) || (all(isfinite(double(bounds))) && abs(diff(double(bounds)))<1e-4)
    low=latex(lo); high=latex(hi); lowRounded=false; highRounded=false;
end
if left && right
    label='\forall s'; selector='Tout le plan s';
elseif left
    label=[sigma '<' high]; selector=['Re(s) < ' char(hi)];
elseif right
    label=[sigma '>' low]; selector=['Re(s) > ' char(lo)];
else
    label=[low '<' sigma '<' high];
    selector=[char(lo) ' < Re(s) < ' char(hi)];
end
if lowRounded || highRounded
    label=[label '\quad(\mathrm{bornes\ arrondies})'];
end
end

function [label,rounded]=borneAffichee(value)
if ~isempty(symvar(value)) || abs(double(value))<0.00005
    label=latex(value); rounded=false;
else
    [label,rounded]=latexCalcul(value);
end
end

