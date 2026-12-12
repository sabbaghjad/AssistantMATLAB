function S=analysePolesZerosLaplace(input,draw)
% Construire H(s) avec les racines saisies puis analyser les sorties demandées.
if nargin<2, draw=false; end
opt=struct('poles','','zeros','','gain','','points','','resultats','');
common={}; seen={};
for part=strtrim(strsplit(char(input),';'))
    if isempty(part{1}), continue; end
    token=regexp(part{1},'^(\w+)\s*=\s*(.*)$','tokens','once');
    assert(~isempty(token),'Option de pôles-zéros inconnue.');
    key=token{1}; value=strtrim(token{2});
    if ismember(key,{'support','rocMin','rocMax','condition','param'})
        common{end+1}=part{1};
    elseif strcmp(key,'stabilite')
        assert(ismember(value,{'stable','instable'}),'Contrainte de stabilité inconnue.');
        common{end+1}=value;
    elseif isfield(opt,key)
        opt.(key)=value;
    else
        error('Option de pôles-zéros inconnue : %s.',key);
    end
    assert(ismember(key,{'condition','param'}) || ~ismember(key,seen),'Option indiquée plusieurs fois : %s.',key);
    seen{end+1}=key;
end
[parts,info,s,restore]=donneesOperationTransformee( ...
    strjoin([{opt.poles opt.zeros opt.gain} common],';'),'Laplace');
t=sym('t');
[P,Z,G,cancelled]=racinesSaisies(parts{1},parts{2},parts{3},[s t]);
selected={'analyse'};
if ~isempty(opt.resultats), selected=strtrim(strsplit(opt.resultats,',')); end
assert(all(ismember(selected,{'analyse','transfert','carte','frequence','impulsion'})),'Résultat inconnu.');
wants=@(key) ismember(key,selected);
N=G*prod([sym(1) s-Z]); D=prod([sym(1) s-P]);
H=simplifyFraction(N/D);
S=struct('H',H,'rows',{{}},'answers',{{}},'copy',['H(s)=' char(H)],'copies',{{}}, ...
    'branches',[],'plots',{{}},'roots',[],'timeName','h(t)','range',[-6 10], ...
    'mapRequested',wants('carte'),'timeRequested',wants('impulsion'));
for condition=info.symbolicConditions
    add('eq',latexCalcul(condition));
end
if cancelled>0
    add('text',sprintf('%d facteur(s) commun(s) annulé(s) avant de déterminer la RdC.',cancelled));
end
if ~isAlways(G==0,'Unknown','false') && ~isAlways(G~=0,'Unknown','false') && ...
        (~isempty(P) || ~isempty(Z))
    add('text','La classification avec un gain libre suppose G ≠ 0. Pour G = 0, le transfert est nul.');
end
if wants('transfert')
    result(['H(s)=G\frac{\prod_k(s-z_k)}{\prod_k(s-p_k)}=' latexCalcul(H)]);
end
if ~any(ismember(selected,{'analyse','carte','frequence','impulsion'})), return; end
[poles,mp]=multiplicitesRacines(P); [zeros,mz]=multiplicitesRacines(Z);
R=struct('poles',poles,'zeros',zeros,'multiplicity',mp,'rational',true, ...
    'improper',numel(Z)>numel(P),'polesKnown',true,'zerosKnown',true, ...
    'family',sym([]),'excluded',sym([]));
S.roots=R;
B=regionsOperationTransformee(R,s,info);
if isempty(B)
    message='Aucune région de convergence compatible avec les contraintes.';
    add('text',message); S.answers{end+1}=['\text{' message '}'];
    return
end
S.branches=B;
if wants('analyse')
    if ~isempty(poles), add('eq',['\sigma_k=\Re(p_k),\quad \sigma_k\in ' latexCalcul(real(poles))]); end
    if any(isAlways(real(poles)==0,'Unknown','false'))
        add('text','Un pôle sur l’axe imaginaire exclut la stabilité BIBO pour toutes les RdC.');
    end
    if R.improper
        add('text','Le quotient impropre produit des dérivées de Dirac. La stabilité BIBO est exclue.');
    else
        add('eq','\mathrm{Stable\ BIBO}\iff \sigma_{\min}<0<\sigma_{\max}');
    end
    for k=1:numel(B)
        support=B(k).causality; if strcmp(support,'bilateral'), support='bilatéral'; end
        if isempty(B(k).stable)
            status='stable BIBO si l’axe imaginaire est dans la RdC';
        elseif B(k).stable, status='stable BIBO';
        else, status='instable BIBO';
        end
        result([B(k).displayLabel '\quad\text{' support ', ' status '}']);
    end
end
if wants('impulsion')
    old=assumptions(t);
    restoreTime=onCleanup(@() restaurerTemps(t,old));
    assume(t,'real');
    [N,D]=numden(H);
    [signals,~,algebra]=inverseLaplace(N,D,s,t,R,vertcat(B.bounds),'H');
    S.rows=[S.rows algebra];
    for k=1:numel(B)
        S.branches(k).expression=signals(k);
        result(['h(t)=' latexCalcul(signals(k)) '\qquad(' B(k).displayLabel ')']);
        S.copies{end+1}=['h(t)=' char(signals(k))];
    end
end
if wants('frequence')
    index=find([B.onAxis],1);
    if isempty(index)
        message='Réponse fréquentielle indisponible pour les RdC retenues : l’inclusion de l’axe imaginaire n’est pas établie.';
        add('text',message); S.answers{end+1}=['\text{' message '}'];
    else
        args={S.copy,['rocMin=' char(B(index).bounds(1))],['rocMax=' char(B(index).bounds(2))]};
        if ~isempty(opt.points), args{end+1}=['points=' opt.points]; end
        F=reponseFrequentielle(strjoin(args,';'),'Laplace',draw,false,false,{R,mz,H},true);
        S.frequency=F; S.plots=F.plots;
        if F.status==1, add('eq','s=j\omega'); end
        if R.improper, add('text','La réponse fréquentielle est au sens des distributions.'); end
        for k=1:numel(F.answers), result(F.answers{k}); end
        if isfield(F,'pointRows'), S.rows=[S.rows F.pointRows]; end
        if isfield(F,'plotError'), add('text',['Graphiques · ' F.plotError]); end
    end
end
if isempty(S.answers), S.answers={'\text{Diagramme des pôles, zéros et RdC}'}; end

    function add(kind,content)
        S.rows{end+1}={kind,content};
    end
    function result(eq)
        add('eq',eq); S.answers{end+1}=eq;
    end
end

function restaurerTemps(t,original)
assume(t,'clear');
if ~isempty(original), assumeAlso(original); end
end
