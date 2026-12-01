function [rows,curves]=comparerSpectres(raw)
parts=split(string(raw),';');
if any(~cellfun('isempty',regexp(cellstr(parts(2:end)),'^\s*r\s*=','once')))
    error('Colle un spectre échantillonné par pulsation à comparer, en les séparant par des points-virgules.');
end
if numel(parts)==1 && contains(raw,'*t)^2')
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
curves=struct('w',{},'y',{},'title',{},'xLabel',{},'yLabel',{},'discrete',{});
w=sym('w','real');
for k=1:numel(parts)
    term=strtrim(char(parts(k)));
    if isempty(term), error('Saisir une expression entre les points-virgules.'); end
    assignment=regexp(term,'^([A-Za-z]\w*)\s*\(\s*(?:w|omega)\s*\)\s*=\s*(.+)$','tokens','once');
    label=sprintf('Spectre %d',k);
    if ~isempty(assignment), label=assignment{1}; term=assignment{2}; end
    sampled=regexp(term,'^repliquesSpectre\((.*),([^,]+)\)$','tokens','once');
    if ~isempty(sampled)
        [details,curve]=echantillonnerSpectre(sampled{1},sampled{2},{},true);
        rows=[rows details]; %#ok<AGROW>
        if ~isempty(curve)
            curve.title=[label ' · ' curve.title];
            curves(end+1)=curve; %#ok<AGROW>
        end
        continue
    end
    symbolicCopy=regexp(term,'^repliques\((.*),we\)$','tokens','once');
    if ~isempty(symbolicCopy)
        [details,curve]=echantillonnerSpectre(symbolicCopy{1},'',{},true);
        rows=[rows details]; %#ok<AGROW>
        if ~isempty(curve)
            curve.title=[label ' · ' curve.title];
            curves(end+1)=curve; %#ok<AGROW>
        end
        continue
    end
    if startsWith(term,'repliques(')
        [details,curve]=fourierEchantillonnage(term,'Comparer les spectres');
        rows=[rows details]; %#ok<AGROW>
        curves(end+1)=struct('w',curve.w,'y',curve.y,'title',[label ' · ' curve.title], ...
            'xLabel','ω / ω₀','yLabel','Spectre / hauteur d’une copie','discrete',false); %#ok<AGROW>
        continue
    end
    omega=sym('omega','real');
    expr=subs(expressionSpectrale(term,omega,{}),omega,w);
    parameters=setdiff(symvar(expr),w);
    symbolic=~isempty(parameters);
    original=expr;
    if symbolic
        expr=subs(expr,parameters,sym(ones(size(parameters))));
        names=arrayfun(@char,parameters,'UniformOutput',false);
        rows{end+1}={'text',['Pour le croquis seulement, les paramètres suivants valent 1 : ' strjoin(names,', ') '.']};
    end
    rows=[rows etapeCalcul(label,{},{},{['S_{' num2str(k) '}(\omega)=' latexCalcul(subs(original,w,sym('omega','real')))]})]; %#ok<AGROW>
    f=matlabFunction(expr,'Vars',w);
    extent=linspace(-10,10,1801);
    values=arrayfun(f,extent);
    for idx=find(~isfinite(values))
        removable=double(limit(expr,w,extent(idx)));
        if isfinite(removable), values(idx)=removable; end
    end
    ordinate='Amplitude';
    if ~isreal(values)
        values=abs(values); label=['Module de ' label];
        ordinate='|X(\omega)|';
    end
    xLabel='ω (rad/s)';
    if symbolic
        if strcmp(ordinate,'Amplitude'), ordinate='X(\omega)'; end
        xLabel=struct('ticks',0,'labels',{{'$0$'}},'height','','centers',[],'ordinate',ordinate);
        label=[label ' · schéma'];
    end
    curves(end+1)=struct('w',extent,'y',values,'title',label,'xLabel',xLabel,'yLabel',ordinate,'discrete',false); %#ok<AGROW>
end
end
