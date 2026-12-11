function R=resoudreSchemaBlocs(schema,choix,parametre,visualiser)
% Élimine les signaux internes du graphe exporté par l’éditeur.
if nargin<3, parametre=''; end
if nargin<4, visualiser=true; end
nodes=schema.nodes; links=schema.links;
if isempty(nodes), error('Dessine un schéma avant de le résoudre.'); end
ids=string({nodes.id}); types=string({nodes.type});
if numel(unique(ids))~=numel(ids), error('Identifiants de blocs en double.'); end
x=find(types=="input"); y=find(types=="output");
if ~isscalar(x) || ~isscalar(y), error('Relie exactement une entrée X et une sortie Y.'); end
discret=strcmp(schema.domain,'z');
if discret, v=sym('z'); sig='z'; else, v=sym('s'); sig='s'; end
n=numel(nodes); W=sym(zeros(n)); conditions=sym([]);
names=arrayfun(@(i)sprintf('V_{%d}',i),1:n,'UniformOutput',false);
names{x}='X'; names{y}='Y';
if isempty(links), error('Relie les ports avant de résoudre le schéma.'); end
[ok,from]=ismember(string({links.source}),ids);
[ok2,to]=ismember(string({links.target}),ids);
if ~all(ok & ok2), error('Un fil désigne un bloc absent.'); end
for i=1:n
    ports=nodes(i).ports;
    if isempty(ports), error('Le bloc %d ne contient aucun port.',i); end
    inputs=ports(strcmp({ports.direction},'in'));
    outputs=ports(strcmp({ports.direction},'out'));
    incoming=find(to==i);
    outgoing=find(from==i);
    if (i~=y && isempty(outgoing)) || numel(inputs)~=numel(incoming)
        error('Vérifie les raccordements du bloc %d (%s).',i,nodes(i).expression);
    end
    if any(~ismember(string({links(outgoing).sourcePort}),string({outputs.id})))
        error('Un fil du bloc %d part d’un port qui n’est pas une sortie.',i);
    end
    gain=sym(1);
    switch types(i)
        case {"gain","transfer"}
            raw=strrep(char(nodes(i).expression),'−','-');
            raw=regexprep(raw,'^\s*H\([sz]\)\s*=\s*','');
            if isempty(regexp(raw,'^[\w.()+*/^\-\s]+$','once'))
                error('Expression invalide dans le bloc %d.',i);
            end
            gain=expressionRationnelleZ(raw);
            [a,b]=numden(gain);
            coeffs(a,v); coeffs(b,v); % une fraction rationnelle dans la variable du domaine
            conditions=ajouterConditions(conditions,b,v);
        case "integrator"
            if discret, error('L’intégrateur 1/s est réservé à Laplace.'); end
            gain=1/v;
        case "derivative"
            if discret, error('Le dérivateur s est réservé à Laplace.'); end
            gain=v;
        case "delay"
            if ~discret, error('Le retard z^{-1} est réservé au domaine Z.'); end
            gain=1/v;
        case {"input","output","sum","junction"}
        otherwise
            error('Type de bloc inconnu.');
    end
    for ip=1:numel(inputs)
        port=inputs(ip);
        j=incoming(strcmp({links(incoming).targetPort},port.id));
        if ~isscalar(j), error('Attribue un seul signal à chaque entrée du bloc %d.',i); end
        weight=gain;
        if types(i)=="sum", weight=port.sign; end
        W(i,from(j))=W(i,from(j))+weight;
    end
end
rows={};
keep=[x y];
reduire=any(ismember(choix,{'reduction','unitaire'}));
[G,etapes,product,ok,reductions]=eliminer(W,keep,names,v,discret,true,visualiser && reduire);
rows=[rows etapes];
if ok
    pivot=simplifyFraction(1-G(y,y));
    if isequal(pivot,sym(0)), error('Le système est singulier. Vérifie les rétroactions.'); end
    conditions=ajouterConditions(conditions,numden(simplifyFraction(product*pivot)),v);
    H=simplifyFraction(G(y,x)/pivot);
    if ~isequal(G(y,y),sym(0))
        rows{end+1}={'title','Isoler la sortie'};
        rows{end+1}={'eq',['\left(' latexSchema(pivot,discret,v,false) '\right)Y(' sig ')=' ...
            latexSchema(G(y,x),discret,v,false) 'X(' sig ')']};
    end
else
    active=setdiff(1:n,x,'stable');
    M=sym(eye(numel(active)))-W(active,active);
    d=simplifyFraction(det(M));
    if isequal(d,sym(0)), error('Le système est singulier. Vérifie les rétroactions.'); end
    conditions=ajouterConditions(conditions,numden(d),v);
    solution=M\W(active,x);
    H=simplifyFraction(solution(active==y));
    rows{end+1}={'text','Une substitution directe manque de pivot. Résolution du système couplé (I−W)v=bX.'};
end
renderedH=latexSchema(H,discret,v,true);
formula=['H(' sig ')=' renderedH];
rows{end+1}={'title','Fonction de transfert équivalente'};
rows{end+1}={'eq',formula};
if ~isempty(conditions)
    parts=arrayfun(@(k)[latexCalcul(conditions(k)) '\ne0'],1:numel(conditions),'UniformOutput',false);
    rows{end+1}={'eq',char(join(string(parts),",\quad "))};
end
R=struct('H',H,'rows',{rows},'answers',{{formula}},'copy',['H(' sig ')=' copieSchema(H,v,discret)], ...
    'plots',struct('label',{},'forward',{},'outside',{},'sign',{}),'conditions',conditions);
R.trace=[];
if visualiser && reduire
    final=struct('label','Schéma réduit','forward',renderedH,'outside','','sign','');
    R.trace=struct('names',{names},'steps',reductions,'final',final,'unit',[]);
end
if any(strcmp(choix,'reduction'))
    R.plots(end+1)=struct('label','Schéma réduit','forward',renderedH,'outside','','sign','');
end
if any(strcmp(choix,'unitaire'))
    [F,C,orientation,commentaire]=retourUnitaire(W,types,x,y,H,names,v,discret);
    f=latexSchema(F,discret,v,true); c=latexSchema(C,discret,v,true);
    R.rows=[R.rows {{'title','Retour unitaire'},{'text',commentaire}, ...
        {'eq',['G_{\rm boucle}=' f ',\qquad G_{\rm sortie}=' c]}, ...
        {'eq',['H(' sig ')=G_{\rm sortie}\frac{G_{\rm boucle}}{1' ...
        orientation 'G_{\rm boucle}}']}}];
    R.plots(end+1)=struct('label','Retour unitaire','forward',f,'outside',c,'sign',orientation);
    if ~isempty(R.trace), R.trace.unit=R.plots(end); end
end
if any(strcmp(choix,'equation'))
    if discret, error('L’équation différentielle est disponible en Laplace.'); end
    [a,b]=numden(H);
    syms t x(t) y(t)
    equation=[equationTemps(b,v,y,t) '=' equationTemps(a,v,x,t)];
    R.rows=[R.rows {{'title','Équation différentielle au repos initial'}, ...
        {'text','Remplacer H(s) par Y(s)/X(s), puis multiplier de part et d’autre par le dénominateur.'}, ...
        {'eq',['\frac{Y(s)}{X(s)}=' renderedH]}, ...
        {'eq',[produitFacteurs(b) 'Y(s)=' produitFacteurs(a) 'X(s)']}, ...
        {'text','Développer les polynômes pour identifier l’ordre de chaque dérivée.'}, ...
        {'eq',['\left(' latexCalcul(expand(b)) '\right)Y(s)=\left(' latexCalcul(expand(a)) '\right)X(s)']}, ...
        {'text','Remplacer chaque puissance s^m par la dérivée d’ordre m.'},{'eq',equation}}];
    R.answers{end+1}=equation;
end
R.stability=[];
if any(strcmp(choix,'stabilite'))
    [stabilityRows,R.stability]=conditionsSchemaBlocs(H,v,conditions,parametre);
    R.rows=[R.rows stabilityRows];
end
end

function [W,rows,product,ok,steps]=eliminer(W,keep,~,v,discret,tracer,capturer)
if nargin<7, capturer=false; end
active=1:size(W,1); rows={}; ok=true;
steps=struct('title',{},'rule',{},'details',{},'removed',{},'focus',{}, ...
    'before',{},'after',{},'active',{},'remaining',{},'changed',{});
zero=sym(0); one=sym(1); product=one;
present=@(a)~arrayfun(@(c)isequal(c,zero),a);
if tracer, captions=containers.Map('KeyType','char','ValueType','char'); end
while true
    if tracer
        arcs=false(size(W));
        arcs(active,active)=present(W(active,active));
        motif=reductionLocaleSchema(arcs,active,keep);
        if ~isempty(motif) && motif.rule==3 && appliquerMotif(motif,arcs), continue; end
        loops=active(present(diag(W(active,active))));
        loops=loops(present(1-diag(W(loops,loops))));
        if ~isempty(loops)
            i=loops(1); loopGain=W(i,i); pivot=1-loopGain;
            if capturer, before=W; else, before=[]; end
            sources=active(active~=i);
            sources=sources(present(W(i,sources)));
            W(i,i)=zero;
            formulas=cell(1,numel(sources));
            loop=caption(loopGain);
            for k=1:numel(sources)
                src=sources(k);
                a=W(i,src);
                W(i,src)=simplifyFraction(a/pivot);
                formulas{k}=['\frac{' caption(a) ...
                    '}{1-\left(' loop '\right)}=' caption(W(i,src))];
            end
            product=product*pivot;
            record('Fermer la boucle (règle 3)','G_{\mathrm{eq}}=\frac{G}{1-L}', ...
                formulas,[],i,active,before,[repmat(i,numel(sources),1) sources(:)]);
            continue
        end
        if ~isempty(motif) && motif.rule~=3 && appliquerMotif(motif,arcs), continue; end
    end
    internal=setdiff(active,keep,'stable');
    if isempty(internal), break; end
    scores=inf(size(internal)); pivots=sym(zeros(size(internal)));
    for k=1:numel(internal)
        i=internal(k);
        pivots(k)=1-W(i,i);
        if isequal(pivots(k),zero), continue; end
        other=active(active~=i);
        inputs=present(W(i,other)); outputs=present(W(other,i));
        scores(k)=nnz(inputs)*nnz(outputs)+2*~isequal(pivots(k),one);
        if tracer && any(inputs & outputs.'), scores(k)=scores(k)-0.5; end
    end
    [best,k]=min(scores);
    if isinf(best), ok=false; return; end
    i=internal(k); pivot=pivots(k); previous=active;
    active(active==i)=[];
    upstream=active(present(W(i,active))); downstream=active(present(W(active,i)));
    if ~isequal(pivot,one), product=product*pivot; end
    if capturer, before=W; else, before=[]; end
    formulas={}; changed=zeros(0,2); parallel=false;
    for dst=downstream(:).'
        for src=upstream(:).'
            direct=W(dst,src); a=W(i,src); b=W(dst,i);
            if isequal(pivot,one) && (isequal(a,one) || isequal(b,one)) && isequal(direct,zero)
                W(dst,src)=a*b;
            else
                W(dst,src)=simplifyFraction(direct+b*a/pivot);
            end
            if tracer
                if isequal(a,one)
                    left=caption(b);
                elseif isequal(b,one)
                    left=caption(a);
                else
                    left=['\left(' caption(b) '\right)\left(' caption(a) '\right)'];
                end
                if ~isequal(direct,zero)
                    left=[caption(direct) '+' left];
                    parallel=true;
                end
                formulas{end+1}=[left '=' caption(W(dst,src))]; %#ok<AGROW>
                changed(end+1,:)=[dst src]; %#ok<AGROW>
            end
        end
    end
    if tracer
        if isempty(formulas)
            title='Retirer un signal sans contribution'; rule='';
        elseif parallel
            title='Combiner les contributions en parallèle (règle 2)';
            rule='G_{\mathrm{eq}}=G_a+G_b';
        else
            title='Substituer un signal intermédiaire'; rule='';
        end
        record(title,rule,formulas,i,i,previous,before,changed);
    end
end

    function applied=appliquerMotif(motif,arcs)
        paths=motif.paths;
        first=paths{1};
        start=first(1); finish=first(end);
        previous=active;
        if capturer, before=W; else, before=[]; end
        gains=cellfun(@gainChemin,paths,'UniformOutput',false);
        equivalent=simplifyFraction(gains{1});
        applied=true;
        switch motif.rule
            case 3
                G=equivalent;
                H=simplifyFraction(gains{2});
                pivot=simplifyFraction(1-G*H);
                if isequal(pivot,zero), applied=false; return; end
                F=simplifyFraction(G/pivot);
                signRule='-';
                if startsWith(char(H),'-')
                    signRule='+';
                    H=-H;
                end
                rule=['G_{\mathrm{eq}}=\frac{G}{1' signRule 'GH}'];
                if isequal(G,one)
                    productText=['\left(' caption(H) '\right)'];
                elseif isequal(H,one)
                    productText=['\left(' caption(G) '\right)'];
                else
                    productText=['\left(' caption(G) '\right)\left(' caption(H) '\right)'];
                end
                detail={['\frac{' caption(G) '}{1' signRule productText '}=' caption(F)]};
                focus=unique([first paths{2}],'stable');
                removed=focus(focus~=finish);
                sources=setdiff(find(arcs(start,:)),focus,'stable');
                W(finish,first(end-1))=zero;
                W(finish,sources)=F*W(start,sources);
                active=setdiff(active,removed,'stable');
                product=product*pivot;
                record('Fermer la boucle (règle 3)',rule,detail,removed,focus,previous,before, ...
                    [repmat(finish,numel(sources),1) sources(:)]);
            case 2
                terms=cellfun(@caption,gains,'UniformOutput',false);
                equivalent=simplifyFraction(sum([gains{:}]));
                removed=[];
                for path=paths
                    path=path{1};
                    W(finish,path(end-1))=zero;
                    removed=[removed path(2:end-1)]; %#ok<AGROW>
                end
                W(finish,start)=equivalent;
                active=setdiff(active,removed,'stable');
                record('Regrouper les branches en parallèle (règle 2)', ...
                    'G_{\mathrm{eq}}=G_1+G_2+\cdots',{[strjoin(terms,'+') '=' caption(equivalent)]}, ...
                    removed,[start removed finish],previous,before,[finish start]);
            case 1
                weights=arrayfun(@(k)W(first(k+1),first(k)),1:numel(first)-1,'UniformOutput',false);
                weights=weights(~cellfun(@(value)isequal(value,one),weights));
                removed=first(2:end-1);
                W(finish,first(end-1))=zero;
                W(finish,start)=equivalent;
                active=setdiff(active,removed,'stable');
                if numel(weights)<2, return; end
                terms=cellfun(@(value)['\left(' caption(value) '\right)'],weights,'UniformOutput',false);
                record('Regrouper les blocs en cascade (règle 1)', ...
                    'G_{\mathrm{eq}}=G_1G_2\cdots',{[strjoin(terms,'') '=' caption(equivalent)]}, ...
                    removed,first,previous,before,[finish start]);
        end
    end

    function gain=gainChemin(path)
        entries=sub2ind(size(W),path(2:end),path(1:end-1));
        gain=prod(W(entries));
    end

    function text=caption(value)
        key=char(value);
        if ~isKey(captions,key), captions(key)=latexSchema(value,discret,v,false); end
        text=captions(key);
    end

    function record(title,rule,details,removed,focus,previous,before,changed)
        rows{end+1}={'title',title};
        if ~isempty(rule), rows{end+1}={'eq',rule}; end
        for ii=1:numel(details), rows{end+1}={'eq',details{ii}}; end
        if capturer
            steps(end+1)=struct('title',title,'rule',rule,'details',{details}, ...
                'removed',removed,'focus',focus,'before',before,'after',W, ...
                'active',previous,'remaining',active,'changed',changed);
        end
    end
end

function list=ajouterConditions(list,polynome,v)
vars=symvar(polynome);
if isempty(vars) || all(arrayfun(@(x)isequal(x,v),vars)), return; end
factors=factor(polynome);
for k=1:numel(factors)
    f=factors(k);
    if ~has(f,v) && ~isempty(symvar(f)) && ~any(arrayfun(@(q)isequal(q,f),list))
        list(end+1)=f; %#ok<AGROW>
    end
end
end

function [F,C,orientation,note]=retourUnitaire(W,types,x,y,H,names,v,discret)
tap=find(arrayfun(@(a)isequal(a,sym(1)),W(y,:)));
for e=find(types=="sum" & ~arrayfun(@(a)isequal(a,sym(0)),W(:,x).'))
    if ~isscalar(tap) || any(tap==[x e]), continue; end
    [G,~,product,ok]=eliminer(W,[x e tap],names,v,discret,false);
    if ok && isequal(product,sym(1)) && isequal(G(e,x),sym(1)) && isequal(G(tap,x),sym(0)) && ...
            isequal(G(e,e),sym(0)) && isequal(G(tap,tap),sym(0)) && ~isequal(G(e,tap),sym(0))
        B=G(e,tap); F=simplifyFraction(G(tap,e)*B); C=simplifyFraction(1/B);
        orientation='-';
        note='Placer le bloc de retour signé B dans la chaîne directe. Prélever le retour unitaire avant le bloc de sortie 1/B. Ce déplacement exige B non nul.';
        return
    end
end
C=sym(1); orientation='+';
if isequal(H,sym(1)), orientation='-'; F=sym(1)/2;
else, F=simplifyFraction(H/(1-H)); end
note='Construire une boucle unitaire équivalente à partir de H. Le signe affiché dans le dénominateur indique la fermeture de la boucle.';
end

function f=equationTemps(P,v,signal,t)
c=coeffs(expand(P),v,'All'); result=sym(0);
for i=1:numel(c)
    k=numel(c)-i;
    if k==0, term=signal; else, term=diff(signal,t,k); end
    result=result+c(i)*term;
end
f=latexCalcul(result);
end

function text=produitFacteurs(p)
factors=factor(p);
if isscalar(factors)
    text=['\left(' latexCalcul(p) '\right)'];
    return
end
parts=cell(1,numel(factors));
for i=1:numel(factors)
    part=latexCalcul(factors(i));
    if ~isempty(symvar(factors(i))), part=['\left(' part '\right)']; end
    parts{i}=part;
end
text=strjoin(parts,'');
end

function f=latexSchema(value,discret,v,main)
if discret && main
    f=fractionZParPuissances(subs(value,v,1/v),v,true);
else
    f=latexCalcul(value);
end
end

function raw=copieSchema(H,v,discret)
if ~discret, raw=char(H); return; end
[a,b]=numden(subs(H,v,1/v));
top=regexprep(char(a),'\<z\>','(z^(-1))');
bottom=regexprep(char(b),'\<z\>','(z^(-1))');
raw=['(' top ')/(' bottom ')'];
end
