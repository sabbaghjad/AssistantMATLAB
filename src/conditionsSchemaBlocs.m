function [rows,stability]=conditionsSchemaBlocs(H,s,exclusions,parameter)
% Classification BIBO de la fonction de transfert bilatérale de Laplace.
[num,den]=numden(H);
stability=[];
rows={{'title','Stabilité BIBO et causalité'}, ...
    {'text','La région causale est à droite du pôle le plus à droite. La région anticausale est à gauche du pôle le plus à gauche. La stabilité exige que la région contienne l’axe imaginaire et que H soit propre.'}, ...
    {'text','Avec des pôles de part et d’autre de l’axe, la bande qui contient cet axe donne une réponse stable bilatérale. Toute autre bande est instable. Un pôle sur l’axe interdit la stabilité.'}};
vars=setdiff(symvar([num den exclusions]),s);
if strlength(strtrim(string(parameter)))==0
    if numel(vars)>1
        rows{end+1}={'text','Le classement par intervalles nécessite un seul paramètre réel. Donne des valeurs aux autres paramètres dans les blocs.'};
        return
    end
    if isempty(vars), k=[]; else, k=vars(1); end
else
    parameter=strtrim(char(parameter));
    if isempty(regexp(parameter,'^[a-zA-Z]\w*$','once')) || strcmp(parameter,char(s))
        error('Indique le nom d’un paramètre réel, par exemple k.');
    end
    k=sym(parameter);
    if ~any(arrayfun(@(variable)isequal(variable,k),vars))
        rows{end+1}={'text','Ce symbole ne figure pas dans la fonction de transfert ni dans les exclusions. Laisse le champ vide pour la détection automatique.'};
        return
    end
    if ~isempty(setdiff(vars,k))
        rows{end+1}={'text','Donne une valeur aux autres paramètres dans les blocs pour obtenir les intervalles.'};
        return
    end
end
try
    cuts=sym([]);
    poles=sym([]);
    realParts=sym([]);
    if ~isempty(k)
        polynomials=[exclusions coeffs(expand(num),s,'All') coeffs(expand(den),s,'All')];
        factors=factor(den);
        candidates=sym([]);
        for f=factors(:).'
            if ~has(f,s), continue; end
            c=coeffs(expand(f),s,'All');
            if numel(c)>3, error('Le dénominateur ne se décompose pas en facteurs d’ordre un ou deux.'); end
            if numel(c)==2
                poles(end+1)=-c(2)/c(1); %#ok<AGROW>
                realParts(end+1)=poles(end); %#ok<AGROW>
            else
                mid=-c(2)/(2*c(1));
                spacing=sqrt((c(2)/c(1))^2-4*c(3)/c(1))/2;
                poles=[poles mid-spacing mid+spacing]; %#ok<AGROW>
                realParts=[realParts mid mid-spacing mid+spacing]; %#ok<AGROW>
            end
            polynomials=[polynomials c]; %#ok<AGROW>
            candidates(end+1)=f; %#ok<AGROW>
            if numel(c)==3
                polynomials(end+1)=c(2)^2-4*c(1)*c(3); %#ok<AGROW>
                candidates(end+1)=2*c(1)*s+c(2); %#ok<AGROW>
            end
        end
        candidates=unique(candidates);
        for i=1:numel(candidates)-1
            for j=i+1:numel(candidates)
                polynomials(end+1)=resultant(candidates(i),candidates(j),s); %#ok<AGROW>
            end
        end
        if has(num,s) && has(den,s), polynomials(end+1)=resultant(num,den,s); end
        for f=polynomials
            if ~has(f,k), continue; end
            if numel(coeffs(expand(f),k,'All'))>5, error('Une frontière du paramètre dépasse le quatrième degré.'); end
            cuts=[cuts reshape(solve(f==0,k,'Real',true,'MaxDegree',4),1,[])]; %#ok<AGROW>
        end
        cuts=unique(cuts);
        [values,order]=sort(double(cuts));
        if any(~isfinite(values)) || any(diff(values)<=0), error('Frontières réelles difficiles à séparer.'); end
        cuts=cuts(order);
    end
    boundary=[-sym(inf) cuts sym(inf)];
    regions=false(2*numel(cuts)+1,7);
    bands=cell(size(regions,1),1);
    values=sym(zeros(1,size(regions,1)));
    for j=1:numel(boundary)-1
        if isempty(cuts), sample=sym(0);
        elseif j==1, sample=boundary(2)-1;
        elseif j==numel(boundary)-1, sample=boundary(end-1)+1;
        else, sample=(boundary(j)+boundary(j+1))/2; end
        i=2*j-1;
        values(i)=sample;
        [regions(i,:),bands{i}]=classer(num,den,exclusions,s,k,sample);
        if j<=numel(cuts)
            values(i+1)=cuts(j);
            [regions(i+1,:),bands{i+1}]=classer(num,den,exclusions,s,k,cuts(j));
        end
    end
catch err
    rows{end+1}={'text',['Intervalles exacts non établis. ' err.message]};
    return
end
if ~isempty(k)
    rows{end+1}={'text',['Paramètre réel étudié · ' char(k) '. Les intervalles portent sur ce paramètre. Les inégalités en Re(s) donnent la région de convergence.']};
    rows{end+1}={'eq',['D(s)=' latexCalcul(den)]};
    if ~isempty(poles)
        labelsPoles=arrayfun(@(i)[sprintf('p_{%d}=',i) latexCalcul(poles(i))],1:numel(poles),'UniformOutput',false);
        rows{end+1}={'eq',char(join(string(labelsPoles),",\quad "))};
    end
    rows{end+1}={'text','Le classement sépare les frontières, vérifie les exclusions du schéma et recalcule les pôles après spécialisation et annulations.'};
else
    rows{end+1}={'eq',['D(s)=' latexCalcul(den)]};
end
labels={'Causal stable','Causal instable','Anticausal stable','Anticausal instable', ...
    'Bilatéral stable','Bilatéral instable','Schéma non défini'};
stability=struct('parameter',k,'H',H,'variable',s, ...
    'examples',struct('label',{},'value',{},'bounds',{}));
% Aux coïncidences, préférer une borne constante si elle convient.
if ~isempty(k)
    depends=has(realParts,k);
    realParts=realParts([find(~depends) find(depends)]);
end
evaluated=cell(size(bands));
if ~isempty(k)
    for j=find(any(regions(:,1:6),2)).'
        evaluated{j}=subs(realParts,k,values(j));
    end
end
for i=1:numel(labels)
    applicable=regions(:,i);
    if i==7 && ~any(applicable), continue; end
    rows{end+1}={'text',labels{i}}; %#ok<AGROW>
    if ~any(applicable)
        rows{end+1}={'text','Aucun cas admissible.'}; %#ok<AGROW>
        continue
    end
    if ~isempty(k)
        rows{end+1}={'eq',[latexCalcul(k) '\in' intervalles(applicable,boundary)]}; %#ok<AGROW>
    end
    if i<=6
        sample=find(applicable,1);
        interval=bands{sample}{i}(1,:);
        stability.examples(end+1)=struct('label',labels{i},'value',values(sample),'bounds',interval);
        rows=[rows lignesRegions(bands,i,applicable,k,boundary,realParts,evaluated)]; %#ok<AGROW>
    end
end
end

function [answers,bands]=classer(num,den,exclusions,s,k,value)
if ~isempty(k)
    num=expand(subs(num,k,value)); den=expand(subs(den,k,value));
    exclusions=subs(exclusions,k,value);
end
answers=false(1,7);
bands=cell(1,6);
if isAlways(den==0,'Unknown','false') || any(arrayfun(@(a)isAlways(a==0,'Unknown','false'),exclusions))
    answers(7)=true; return
end
[num,den]=numden(simplifyFraction(num/den));
proper=numel(coeffs(expand(num),s,'All'))<=numel(coeffs(expand(den),s,'All'));
negative=0; positive=0; axis=0;
realParts=sym([]);
factors=factor(den);
for f=factors(:).'
    if ~has(f,s), continue; end
    c=coeffs(expand(f),s,'All');
    signs=arrayfun(@(t)signe(t/c(1)),c(2:end));
    switch numel(signs)
        case 1
            realParts(end+1)=-c(2)/c(1); %#ok<AGROW>
            negative=negative+(signs(1)>0);
            positive=positive+(signs(1)<0);
            axis=axis+(signs(1)==0);
        case 2
            mid=-c(2)/(2*c(1));
            discriminant=(c(2)/c(1))^2-4*c(3)/c(1);
            if signe(discriminant)>0
                realParts=[realParts mid+sqrt(discriminant)/2 mid-sqrt(discriminant)/2]; %#ok<AGROW>
            else
                realParts(end+1)=mid; %#ok<AGROW>
            end
            if signs(2)<0, negative=negative+1; positive=positive+1;
            elseif signs(2)==0
                axis=axis+1+(signs(1)==0);
                negative=negative+(signs(1)>0);
                positive=positive+(signs(1)<0);
            else
                axis=axis+2*(signs(1)==0);
                negative=negative+2*(signs(1)>0);
                positive=positive+2*(signs(1)<0);
            end
        otherwise
            error('Le dénominateur ne se décompose pas en facteurs d’ordre un ou deux.');
    end
end
causal=proper && ~positive && ~axis;
anti=proper && ~negative && ~axis;
distinct=sym([]);
for p=realParts
    if ~any(arrayfun(@(q)isAlways(p==q,'Unknown','false'),distinct))
        distinct(end+1)=p; %#ok<AGROW>
    end
end
if isempty(distinct)
    left=-sym(inf); right=sym(inf);
else
    [sorted,order]=sort(double(distinct));
    if any(diff(sorted)<=0), error('Parties réelles trop proches pour établir l’ordre.'); end
    distinct=distinct(order);
    left=distinct(1); right=distinct(end);
end
if isempty(distinct)
    bands{1+~causal}=[left right];
    bands{3+~anti}=[left right];
else
    bands{1+~causal}=[right sym(inf)];
    bands{3+~anti}=[-sym(inf) left];
end
for j=1:numel(distinct)-1
    stable=proper && signe(distinct(j))<0 && signe(distinct(j+1))>0;
    i=5+~stable;
    bands{i}=[bands{i}; distinct(j) distinct(j+1)];
end
answers(1:6)=~cellfun(@isempty,bands);
end

function rows=lignesRegions(bands,category,applicable,k,boundary,candidates,evaluated)
rules={}; matches=false(numel(applicable),0);
for i=find(applicable).'
    intervals=bands{i}{category};
    atSample=evaluated{i};
    for j=1:size(intervals,1)
        ends=intervals(j,:);
        missing=false;
        if ~isempty(k)
            for e=1:2
                if ~isfinite(double(ends(e))), continue; end
                same=arrayfun(@(v)isAlways(v==ends(e),'Unknown','false'),atSample);
                if any(same), ends(e)=candidates(find(same,1));
                elseif mod(i,2)==1, missing=true; end
            end
        end
        if missing, continue; end
        rule=borneLatex(ends);
        index=find(strcmp(rules,rule),1);
        if isempty(index), rules{end+1}=rule; index=numel(rules); end %#ok<AGROW>
        matches(i,index)=true;
    end
end
rows={};
for j=1:numel(rules)
    label=['\mathrm{RdC}:\quad ' rules{j}];
    if ~isempty(k)
        label=[latexCalcul(k) '\in' intervalles(matches(:,j),boundary) ...
            ':\quad ' label];
    end
    rows{end+1}={'eq',label}; %#ok<AGROW>
end
end

function rule=borneLatex(ends)
lower=~isequal(ends(1),-sym(inf)); upper=~isequal(ends(2),sym(inf));
rule='\mathrm{Re}(s)';
if lower && ~upper, rule=[rule '>' latexCalcul(ends(1))]; return; end
if lower, rule=[latexCalcul(ends(1)) '<' rule]; end
if upper, rule=[rule '<' latexCalcul(ends(2))]; end
if ~lower && ~upper, rule='\mathrm{plan\ }s\mathrm{\ entier}'; end
end

function v=signe(x)
if isAlways(x==0,'Unknown','false'), v=0;
elseif isAlways(x>0,'Unknown','false'), v=1;
elseif isAlways(x<0,'Unknown','false'), v=-1;
else, error('Un signe de coefficient réel ne peut pas être établi exactement.'); end
end

function text=intervalles(included,bounds)
starts=find(diff([false; included])==1);
stops=find(diff([included; false])==-1);
parts=cell(size(starts));
for k=1:numel(starts)
    a=starts(k); b=stops(k);
    if a==b && mod(a,2)==0
        parts{k}=['\{' latexCalcul(bounds(a/2+1)) '\}'];
        continue
    end
    left=latex(bounds(floor(a/2)+1)); right=latex(bounds(ceil(b/2)+1));
    open='('; close=')';
    if mod(a,2)==0, open='['; end
    if mod(b,2)==0, close=']'; end
    parts{k}=[open left ',' right close];
end
text=char(join(string(parts),"\cup"));
end
