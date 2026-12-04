function [rows,formula,curve,copyText,bandPlot]=fourierEnergie(raw,method,known,draw)
% Calculs d'énergie à partir du signal temporel ou de son spectre.
raw=strtrim(char(raw));
w=sym('omega','real');
curve=[]; copyText=''; bandPlot=[];
if strcmp(method,'bande')
    [raw,bands,factor,symmetry]=optionsEnergieBande(raw);
    [raw,info]=optionsEnonce(raw);
    known=[known info.parameters];
end
if contains(raw,';'), error('Écrire les valeurs directement dans la formule.'); end
given=regexp(raw,'^[XxYy]\((?:omega|w)\)\s*=\s*(.+)$','tokens','once');
if ~isempty(given)
    X=expressionSpectrale(given{1},w,known);
    rows=etapeCalcul('Spectre donné',{},{},{['X(\omega)=' latexCalcul(X)]});
elseif ~isempty(regexp(raw,'\<(w|omega)\>','once')) && isempty(regexp(raw,'\<t\>','once'))
    X=expressionSpectrale(raw,w,known);
    rows=etapeCalcul('Spectre donné',{},{},{['X(\omega)=' latexCalcul(X)]});
elseif ~isempty(regexpi(raw,'(?:u|echelon)\([^()]+\)\s*-\s*(?:u|echelon)\([^()]+\)','once'))
    [rows,legacyCurve,X,formula]=densiteSpectrale(raw,known);
    if strcmp(method,'densite')
        if draw, curve=legacyCurve; end
        copyText=['abs(' char(X) ')^2'];
        return
    end
    stop=find(cellfun(@(row) strcmp(row{1},'title') && strcmp(row{2},'Densité spectrale d’énergie'),rows),1);
    rows=rows(1:stop-1);
elseif strcmp(method,'parseval') && contains(raw,'sinc(')
    [rows,~,answers,copyText]=fourierEchantillonnage(raw,'Énergie par Parseval',known);
    formula=answers{1};
    return
elseif ~isempty(regexpi(raw,'(?:rect|trian|sinc)','once'))
    signal=regexprep(raw,'^x\(t\)\s*=\s*','');
    sol=fourierFenetres(signal,known,false);
    X=spectreFenetres(sol);
    pieces=arrayfun(@(term) latexFenetre(struct('terms',term)),sol.terms,'UniformOutput',false);
    rows=demarcheFormes(sol.terms,pieces,'X');
else
    [~,X,rows,conditions]=fourierProprietes(raw,known);
    for k=1:numel(conditions), rows{end+1}={'eq',conditions{k}}; end
    rows{end+1}={'eq',['X(\omega)=' latexCalcul(X)]};
end

if ~isempty(findSymType(X,'dirac'))
    error('La relation d’énergie ne permet pas de mettre des Dirac au carré. Un signal à raies non nul n’est pas un signal d’énergie finie.');
end
density=abs(X)^2;
if strcmp(method,'bande')
    [bandRows,formula,bandPlot,copyText]=fourierEnergieBande(X,w,bands,factor,symmetry,draw);
    rows=[rows bandRows];
    return
elseif strcmp(method,'densite')
    formula=['P_D(\omega)=' latexCalcul(density)];
    rows=[rows etapeCalcul('Densité spectrale d’énergie',{'P_D(\omega)=|X(\omega)|^2'},{},{formula})];
    copyText=['abs(' char(X) ')^2'];
else
    integrand=latexCalcul(density);
    formula=['E_x=\frac{1}{2\pi}\int_{-\infty}^{\infty}' integrand '\,d\omega'];
    if isempty(setdiff(symvar(X),w))
        try
            value=int(density,w,-inf,inf)/(2*sym(pi));
            if isempty(findSymType(value,'int')) && isempty(symvar(value))
                if isequal(value,sym(inf))
                    formula=[formula '=\infty'];
                elseif isAlways(value>=0,'Unknown','false') && isAlways(value<inf,'Unknown','false')
                    formula=[formula '=' latexCalcul(value)];
                end
            end
        catch
            % Conserver la relation exacte si MATLAB ne trouve pas de primitive.
        end
    end
    rows=[rows etapeCalcul('Relation de Parseval',{paireFourier('Relation de Parseval')},{},{formula})];
end
if draw && isempty(setdiff(symvar(X),w))
    grid=linspace(-20,20,1600);
    try
        fun=matlabFunction(X,'Vars',w);
        values=fun(grid)+zeros(size(grid));
        if isequal(size(values),size(grid)), curve=[grid;abs(values).^2]; end
    catch err
        rows{end+1}={'text',['Graphique : ' err.message]};
    end
end
end

function [raw,bands,factor,mirror]=optionsEnergieBande(raw)
parts=strtrim(strsplit(raw,';'));
keep=true(size(parts)); bands={}; factor='1'; mirror=false; seen={};
for k=2:numel(parts)
    option=regexp(parts{k},'^(bandes|facteur|miroir)\s*=\s*(.+)$','tokens','once');
    if isempty(option), continue; end
    assert(~ismember(option{1},seen),'Chaque option d’énergie doit être donnée une seule fois.');
    seen{end+1}=option{1};
    keep(k)=false;
    switch option{1}
        case 'bandes', bands=strsplit(option{2},'|');
        case 'facteur', factor=option{2};
        case 'miroir'
            assert(ismember(option{2},{'oui','non'}),'Utiliser miroir=oui ou miroir=non.');
            mirror=strcmp(option{2},'oui');
    end
end
assert(~isempty(bands),'Indiquer les bornes en rad/s, par exemple bandes=0,2*sqrt(3).');
raw=strjoin(parts(keep),';');
end
