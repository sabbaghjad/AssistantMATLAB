function [rows,curves]=comparerSpectres(raw)
parts=split(string(raw),';');
if (numel(parts)==1 && contains(raw,'*t)^2')) || ...
        (numel(parts)==2 && startsWith(strtrim(parts(2)),'r='))
    [rows,curves]=fourierEchantillonnage(raw,'Comparer les spectres');
    return
end
if numel(parts)==2
    setting=regexp(char(strtrim(parts(2))),'^we\s*=\s*(.+)$','tokens','once');
    if ~isempty(setting)
        [~,~,~,sampled]=fourierEchantillonnage(parts(1),'Échantillonnage');
        [rows,curves]=fourierEchantillonnage(strrep(sampled,',we)',[',' setting{1} ')']),'Comparer les spectres');
        return
    end
end
rows={{'title','Spectres comparés'},{'text','Chaque expression est tracée dans l’ordre de saisie.'}};
curves=struct('w',{},'y',{},'title',{},'xLabel',{},'yLabel',{});
w=sym('w','real');
for k=1:numel(parts)
    term=strtrim(char(parts(k)));
    if isempty(term), error('Saisir une expression entre les points-virgules.'); end
    assignment=regexp(term,'^([A-Za-z]\w*)\s*\(\s*(?:w|omega)\s*\)\s*=\s*(.+)$','tokens','once');
    label=sprintf('Spectre %d',k);
    if ~isempty(assignment), label=assignment{1}; term=assignment{2}; end
    if startsWith(term,'repliques(')
        [details,curve]=fourierEchantillonnage(term,'Comparer les spectres');
        rows=[rows details]; %#ok<AGROW>
        curves(end+1)=struct('w',curve.w,'y',curve.y,'title',[label ' · ' curve.title], ...
            'xLabel','ω / ω₀','yLabel','Spectre / hauteur d’une copie'); %#ok<AGROW>
        continue
    end
    omega=sym('omega','real');
    expr=subs(expressionSpectrale(term,omega,{}),omega,w);
    if ~isempty(setdiff(symvar(expr),w))
        error('Définir chaque spectre en fonction de w, par exemple X(w)=sin(w).');
    end
    rows=[rows etapeCalcul(label,{},{},{['S_{' num2str(k) '}(\omega)=' latexCalcul(subs(expr,w,sym('omega','real')))]})]; %#ok<AGROW>
    f=matlabFunction(expr,'Vars',w);
    extent=linspace(-10,10,1801);
    values=arrayfun(f,extent);
    for idx=find(~isfinite(values))
        removable=double(limit(expr,w,extent(idx)));
        if isfinite(removable), values(idx)=removable; end
    end
    if ~isreal(values)
        values=abs(values); label=['Module de ' label];
    end
    curves(end+1)=struct('w',extent,'y',values,'title',label,'xLabel','ω (rad/s)','yLabel','Amplitude'); %#ok<AGROW>
end
end
