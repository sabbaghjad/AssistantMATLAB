function sol = fourierFenetres(raw, known, withText)
% Transformée bilatérale ELE-265 pour une somme de fenêtres modulées.
arguments
    raw (1,1) string
    known cell = {}
    withText (1,1) logical = true % Inclure les résumés de format texte.
end
src = regexprep(char(raw),'\s+','');
reading=src;
src = regexprep(src,'^x\(t\)=','','ignorecase');
src = regexprep(src,'(?:rectangle|rect)\(','rect(','ignorecase');
src = regexprep(src,'(?:triangle|trian)\(','trian(','ignorecase');
src = regexprep(src,'(?:echelon|u)\(','u(','ignorecase');
src = regexprep(src,'\[([^\[\]]+)\]','($1)');
% Le facteur de modulation du TP peut être distribué sur la fenêtre.
src = regexprep(src,'^\(1\+cos\(([^()]+)\)\)\*','cosplus($1)*','ignorecase');
gate='\(u\(t(?<left>[+-](?:\d+(?:\.\d*)?|\.\d+))?\)-u\(t(?<right>[+-](?:\d+(?:\.\d*)?|\.\d+))?\)\)';
while true
    [i,j,m]=regexp(src,gate,'start','end','names','once');
    if isempty(i), break; end
    limits=[0 0];
    if isfield(m,'left') && ~isempty(m.left), limits(1)=-str2double(m.left); end
    if isfield(m,'right') && ~isempty(m.right), limits(2)=-str2double(m.right); end
    if limits(2)<=limits(1), error('Saisir les deux échelons par bornes croissantes.'); end
    src=[src(1:i-1) sprintf('rect(t%+.16f,%.16f)',-mean(limits),diff(limits)) src(j+1:end)];
end
parts = splitTerms(src);
vars = struct;
for k=1:numel(known)
    m=regexp(strtrim(known{k}),'^([A-Za-z]\w*)\s*=\s*(.+)$','tokens','once');
    if isempty(m) || ismember(m{1},{'t','omega','pi'})
        error('Paramètre attendu sous la forme T=4.');
    end
    if isfield(vars,m{1}), error('Paramètre fourni deux fois : %s.',m{1}); end
    v=scalar(m{2},struct);
    if ~isempty(symvar(v)), error('Une valeur connue doit être numérique.'); end
    vars.(m{1})=v;
end
sol.terms=struct('shape',{},'amp',{},'center',{},'width',{},'mod',{},'freq',{});
sol.steps={}; sol.params={}; spectra={}; used={};
for k=1:numel(parts)
    card=regexp(parts{k},'^(?<sign>[+-]?)(?<amp>(?:.+\*)?)(?<kind>sincpi|sinc)\((?<scale>(?:[^()]+\*)?)t\)$','names','once','ignorecase');
    if ~isempty(card)
        a='1'; b='1';
        if ~isempty(card.amp), a=card.amp(1:end-1); end
        if ~isempty(card.scale), b=card.scale(1:end-1); end
        A=scalar([card.sign a],vars); B=abs(scalar(b,vars));
        used=[used names(a) names(b)]; %#ok<AGROW>
        if strcmpi(card.kind,'sincpi'), B=sym(pi)*B; end
        if isequal(B,sym(0)), error('Une échelle nulle donne un signal constant. Utiliser une transformée à raies.'); end
        sol.terms(end+1)=struct('shape','sinc','amp',A,'center',sym(0),'width',B,'mod','','freq',sym(0));
        if ~withText, continue; end
        shownB=texteCalcul(B);
        sol.steps{end+1}=sprintf('Dualité rectangle–sinc et changement d’échelle : pour sin(Bt)/(Bt), le spectre est un rectangle de demi-largeur B = %s rad/s.',shownB);
        sol.params{end+1}=sprintf('Support temporel infini. Bande |ω| ≤ %s rad/s, pour %s > 0.',shownB,shownB);
        spectra{end+1}=sprintf('(%s)·rect(ω,%s)',texteCalcul(A*sym(pi)/B),texteCalcul(2*B));
        continue
    end
    m=regexp(parts{k},'^(?<sign>[+-]?)(?<factors>.*?)(?<shape>rect|trian)\(t(?<shift>[+-][^,]+)?,(?<width>[^()]+)\)$','names','once');
    if isempty(m), error('Terme non reconnu : %s. Exemple : 2*cos(3*t)*rect(t-1,4).',parts{k}); end
    pre=m.factors; mod=''; freq=sym(0);
    if ~isempty(pre)
        if pre(end)~='*', error('Insérer * avant la fenêtre.'); end
        pre=pre(1:end-1);
        trig=regexp(pre,'^(?<amp>(?:.+\*)?)(?<mod>cosplus|cos|sin)\((?<arg>[^()]+)\)$','names','once','ignorecase');
        if ~isempty(trig)
            mod=lower(trig.mod); pre='';
            if ~isempty(trig.amp), pre=trig.amp(1:end-1); end
            if strcmp(trig.arg,'t'), arg='1';
            elseif endsWith(trig.arg,'*t'), arg=trig.arg(1:end-2);
            else, error('Écrire la modulation sous la forme cos(b*t) ou sin(b*t).'); end
            freq=scalar(arg,vars); used=[used names(arg)]; %#ok<AGROW>
        end
    end
    if isempty(pre), pre='1'; end
    amp=scalar([m.sign pre],vars);
    shift=''; if isfield(m,'shift'), shift=m.shift; end
    if isempty(shift), shift='0'; end
    center=-scalar(shift,vars); width=scalar(m.width,vars);
    used=[used names(pre) names(shift) names(m.width)]; %#ok<AGROW>
    if isempty(symvar(width)) && double(width)<=0, error('La largeur totale doit être strictement positive.'); end
    tr=struct('shape',m.shape,'amp',amp,'center',center,'width',width,'mod',mod,'freq',freq);
    sol.terms(end+1)=tr;
    if ~withText, continue; end
    if strcmp(tr.shape,'rect')
        pair='Rectangle : T sinc(ωT/2)'; factor=width; argscale=width/2; power='';
    else
        pair='Triangle : (T/2) sinc²(ωT/4)'; factor=width/2; argscale=width/4; power='²';
    end
    gain=texteCalcul(amp*factor); scale=texteCalcul(argscale);
    shownCenter=texteCalcul(center); shownWidth=texteCalcul(width);
    kernel=@(w) sprintf('(%s)·sinc((%s)·%s)%s·exp(−j·%s·(%s))',gain,scale,w,power,w,shownCenter);
    spec=kernel('ω');
    sol.steps{end+1}=sprintf('%s. Amplitude %s, largeur %s s, centre %s s. Décalage : multiplier par exp(−jωc).',pair,texteCalcul(amp),shownWidth,shownCenter);
    if ~isempty(mod)
        shownFreq=texteCalcul(freq);
        lo=kernel(['(ω−(' shownFreq '))']); hi=kernel(['(ω+(' shownFreq '))']);
        if strcmp(mod,'sin'), spec=['(' lo ' − ' hi ')/(2j)'];
        elseif strcmp(mod,'cos'), spec=['(' lo ' + ' hi ')/2'];
        else, spec=[spec ' + (' lo ' + ' hi ')/2']; end
        sol.steps{end+1}=['Modulation par exponentielles complexes, pulsation ' shownFreq ' rad/s.'];
    end
    spectra{end+1}=spec;
    sol.params{end+1}=sprintf('Terme %d : bornes c ± T/2 = [%s, %s] s. Condition : %s > 0.',k,texteCalcul(center-width/2),texteCalcul(center+width/2),shownWidth);
end
unused=setdiff(fieldnames(vars),used);
if ~isempty(unused), error('Paramètre absent de l’expression : %s.',unused{1}); end
if ~withText, return; end
sol.reading=regexprep(reading,'^x\(t\)=','','ignorecase'); sol.result=strjoin(spectra,' + ');
if numel(parts)>1, sol.steps{end+1}='Linéarité : additionner les spectres complexes de chaque terme.'; end
end

function parts=splitTerms(src)
depth=0; start=1; parts={};
for k=1:length(src)
    c=src(k);
    if c=='(', depth=depth+1; elseif c==')', depth=depth-1;
    elseif depth==0 && k>start && any(c=='+-') && ~any(src(k-1)=='*/^')
        parts{end+1}=src(start:k-1); start=k;
    end
    if depth<0, error('Vérifier les parenthèses.'); end
end
if depth~=0, error('Vérifier les parenthèses.'); end
parts{end+1}=src(start:end);
end

function ids=names(s)
ids=regexp(s,'[A-Za-z]\w*','match');
end

function v=scalar(s,vars)
s=regexprep(s,'\s+','');
atom='(?:\d+(?:\.\d*)?|\.\d+|[A-Za-z]\w*)';
if isempty(regexp(s,['^[+-]?' atom '(?:[*/][+-]?' atom ')*$'],'once')) || any(ismember(names(s),{'t','omega','i','j','Inf','NaN'}))
    error('Coefficient réel attendu : nombre, paramètre, produit ou quotient (ex. 2*T).');
end
% Conserver les décimales saisies sous forme rationnelle exacte, même dans 2.5*T.
[startAt,endAt]=regexp(s,'(?<![\w.])(?:\d+\.\d+|\.\d+)');
for k=numel(startAt):-1:1
    token=s(startAt(k):endAt(k)); dot=find(token=='.');
    digits=strrep(token,'.','');
    s=[s(1:startAt(k)-1) '(' digits '/10^' num2str(numel(token)-dot) ')' s(endAt(k)+1:end)];
end
v=str2sym(s);
for name=fieldnames(vars)', v=subs(v,sym(name{1}),vars.(name{1})); end
if isempty(symvar(v)) && (~isfinite(double(v)) || ~isreal(double(v))), error('Valeur réelle finie requise.'); end
end
