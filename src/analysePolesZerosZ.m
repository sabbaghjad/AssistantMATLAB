function S=analysePolesZerosZ(input,draw)
% Analyse directe : les racines fournies évitent la résolution polynomiale.
if nargin<2, draw=false; end
parts=strtrim(strsplit(char(input),';'));
opt=struct('poles','','zeros','','gain','','support','','stabilite','','rocMin','','rocMax','','Fe','','points','','resultats','','condition','');
for k=1:numel(parts)
    if isempty(parts{k}), continue; end
    token=regexp(parts{k},'^(\w+)\s*=\s*(.*)$','tokens','once');
    assert(~isempty(token) && isfield(opt,token{1}),'Option de pôles-zéros inconnue.');
    assert(isempty(opt.(token{1})),'Option indiquée plusieurs fois : %s.',token{1});
    opt.(token{1})=strtrim(token{2});
end
z=sym('z');
assert(ismember(opt.support,{'','causal','anticausal','bilateral'}) && ismember(opt.stabilite,{'','stable','instable'}),'Support ou stabilité inconnus.');
if ~isempty(opt.condition)
    condition=expressionRationnelleZ(opt.condition);
    variables=symvar(condition);
    assert(~isempty(variables) && ~any(ismember(variables,[z sym('n') sym('q')])), 'La condition doit porter sur les paramètres libres.');
    original=assumptions(variables);
    restore=onCleanup(@() restaurer(variables,original));
    assumeAlso(condition);
end
P=lireListe(opt.poles); Z=lireListe(opt.zeros);
G=sym('G'); if ~isempty(opt.gain), G=expressionRationnelleZ(opt.gain); end
assert(isscalar(G) && ~any(has(G,[z sym('n') sym('q')])),'Le gain doit être scalaire et indépendant de z.');
if isempty(symvar(G)), assert(isfinite(double(G)),'Le gain doit être fini.'); end
assert(isempty([P Z]) || ~any(has([P Z],[z sym('n') sym('q')]),'all'),'Les racines doivent être indépendantes de z.');
selected=strsplit(opt.resultats,',');
if isempty(opt.resultats), selected={'analyse'}; end
assert(all(ismember(selected,{'analyse','transfert','carte','frequence','impulsion','difference'})),'Résultat inconnu.');
wants=@(key) ismember(key,selected);
N=G*prod([sym(1) z-Z]); D=prod([sym(1) z-P]);
S=struct('rows',{{}},'answers',{{}},'copy','','branches',[],'plots',{{}},'maps',false,'mapRequested',wants('carte'),'n',-12:22,'sequenceName','h[n]','H',sym(0));
add('title','Construction depuis les pôles et zéros');
if ~isAlways(G~=0,'Unknown','false') && ~isAlways(G==0,'Unknown','false'), add('text','Gain libre, supposé non nul pour la classification.'); end
if ~isempty(opt.condition), add('eq',latexCalcul(condition)); end
if wants('transfert'), add('eq',['H(z)=\frac{' latex(N) '}{' latex(D) '}']); end
% Annulations exactes, une occurrence à la fois.
count=0;
for k=numel(P):-1:1
    if isempty(Z), break; end
    j=find(isAlways(Z==P(k),'Unknown','false'),1);
    if ~isempty(j), P(k)=[]; Z(j)=[]; count=count+1; end
end
if count>0, add('text',sprintf('%d annulation(s) exacte(s) de pôle et zéro.',count)); end
if isAlways(G==0,'Unknown','false'), P=reshape(sym([]),1,0); Z=P; add('text','Gain nul : transfert nul, aucun pôle et tous les points finis sont des zéros.'); end
H=simplifyFraction(G*prod([sym(1) z-Z])/prod([sym(1) z-P])); S.H=H;
S.copy=['H(z)=' char(H)];
if wants('transfert')
    result=['H(z)=\frac{' latexCalcul(expand(G*prod([sym(1) z-Z]))) '}{' latexCalcul(expand(prod([sym(1) z-P]))) '}'];
    add('eq',result); S.answers{end+1}=result;
end
if ~any(ismember(selected,{'analyse','carte','frequence','impulsion','difference'})), return; end
% Les pôles à zéro excluent l'origine mais ne créent pas d'anneau supplémentaire.
r=reshape(sym([]),1,0);
for k=1:numel(P)
    v=simplify(abs(P(k)));
    if isAlways(v==0,'Unknown','false'), continue; end
    if ~isAlways(v>0,'Unknown','false')
        add('text','Cas générique : les pôles symboliques sont supposés non nuls. Pour leur annulation, préciser une condition ou leur valeur.');
    end
    if isempty(r), r=v; continue; end
    if any(isAlways(r==v,'Unknown','false')), continue; end
    before=find(isAlways(v<r,'Unknown','false'),1);
    if isempty(before), before=numel(r)+1; end
    assert((before==1 || all(isAlways(r(1:before-1)<v,'Unknown','false'))) && ...
        (before>numel(r) || all(isAlways(r(before:end)>v,'Unknown','false'))), ...
        'L’ordre des modules est indéterminé : préciser les valeurs des paramètres.');
    r=[r(1:before-1) v r(before:end)];
end
bounds=[sym(0) r sym(inf)];
zero=isempty(P) || ~any(isAlways(P==0,'Unknown','false'));
infty=numel(Z)<=numel(P) || isAlways(G==0,'Unknown','false');
vanishesAtZero=zero && ((~isempty(Z) && any(isAlways(Z==0,'Unknown','false'))) || isAlways(G==0,'Unknown','false'));
if isempty(r), type='FIR'; else, type='IIR'; end
S.type=type;
for k=1:numel(bounds)-1
    lo=bounds(k); hi=bounds(k+1);
    B=brancheZ(lo,hi,zero,infty);
    causal=B.includesInfinity;
    anti=B.includesZero;
    if causal, support='causal'; elseif anti, support='anticausal'; else, support='bilateral'; end
    if causal && anti && strcmp(opt.support,'anticausal'), support='anticausal'; end
    if ~isempty(opt.support) && ~strcmp(opt.support,support), continue; end
    if ~match(opt.rocMin,lo) || ~match(opt.rocMax,hi), continue; end
    stable=isAlways(lo<1 & hi>1,'Unknown','false');
    unstable=isAlways(lo>=1 | hi<=1,'Unknown','false');
    if strcmp(opt.stabilite,'stable') && unstable || strcmp(opt.stabilite,'instable') && stable, continue; end
    B.support=support; B.stable=stable; B.unstable=unstable;
    S.branches=[S.branches B];
end
if isempty(S.branches)
    if strcmp(opt.stabilite,'stable') && ~isempty(r) && any(isAlways(r==1,'Unknown','false'))
        add('text','Un pôle se trouve sur le cercle unité : aucune réalisation stable n’est possible.');
        S.answers={['\mathrm{' type '}'], '\mathrm{Aucune\ RdC\ stable}'};
        return
    end
    error('Aucune RdC compatible avec les contraintes indiquées.');
end
if wants('analyse')
    add('title','RdC, support et stabilité');
    if isempty(r)
        add('text','Aucun pôle non nul après simplification : réponse impulsionnelle de durée finie.');
    else
        add('eq',['r_k=|p_k|,\quad r_k\in' latexCalcul(r)]);
        add('text','Les modules distincts des pôles non nuls déterminent les frontières de la RdC.');
    end
    add('eq','\mathrm{BIBO\ stable}\iff r_{\min}<1<r_{\max}');
    if ~zero, add('text','L’origine est exclue : le transfert réduit possède un pôle en z=0.'); end
    if ~infty, add('text','L’infini est exclu : le numérateur est de degré supérieur au dénominateur (avance).'); end
    add('eq',['\mathrm{' type '}']); S.answers{end+1}=['\mathrm{' type '}'];
    for B=S.branches
        verdict='Stabilité conditionnelle';
        if B.stable, verdict='Stable : cercle unité inclus'; elseif B.unstable, verdict='Instable : cercle unité exclu'; end
        supportText=B.support; if strcmp(supportText,'bilateral'), supportText='bilatéral'; end
        if B.includesZero && B.includesInfinity, supportText='causal et anticausal (n=0)'; end
        label=[B.displayLabel '\quad\text{' supportText ' ; ' verdict '}'];
        add('eq',label); S.answers{end+1}=label;
        if ~B.stable && ~B.unstable
            add('eq',['\mathrm{Stable\ si}\quad ' latexCalcul(B.limits(1)) '<1<' latexCalcul(B.limits(2))]);
        end
    end
    if any(strcmp({S.branches.support},'anticausal')) && ~vanishesAtZero
        add('text','Anticausal au sens n ≤ 0 : la valeur en n=0 peut être non nulle.');
    end
end
if wants('carte') && draw
    S.maps=isempty(symvar([P Z])) && all(arrayfun(@(b) ~isempty(b.bounds),S.branches));
    if S.maps, S.poles=double(P); S.zeros=double(Z); S.coordonnees={Z,P}; end
end
if wants('frequence')
    for B=S.branches
        if ~B.stable, continue; end
        args={S.copy,['rocMin=' char(B.limits(1))],['rocMax=' char(B.limits(2))]};
        if ~isempty(opt.Fe), args{end+1}=['Fe=' opt.Fe]; end
        if ~isempty(opt.points), args{end+1}=['points=' opt.points]; end
        [rp,mp]=groupes(P); [rz,mz]=groupes(Z);
        R=struct('poles',rp,'zeros',rz,'multiplicity',mp,'rational',true,'improper',~infty);
        F=reponseFrequentielle(strjoin(args,';'),'Z',draw,false,true,{R,mz,H});
        S.frequency=F;
        if isfield(F,'evaluationPoints'), S.evaluationPoints=F.evaluationPoints; end
        S.rows=[S.rows F.rows]; S.answers=[S.answers F.answers]; S.plots=F.plots;
        if isempty(opt.Fe) && ~isempty(rz)
            % Analyse d’un filtre fourni (TP 5.24 d), sans concevoir un filtre.
            unit=rz(isAlways(abs(rz)==1,'Unknown','false'));
            angles=sym([]); if ~isempty(unit), angles=unique(abs(angle(unit))); end
            for theta=reshape(angles,1,[])
                if isAlways(theta==0,'Unknown','false'), continue; end
                f0=sym('f_0');
                add('eq',['\Omega_0=' latexCalcul(theta) ',\quad F_e=\frac{2\pi f_0}{|\Omega_0|}=' latexCalcul(2*sym(pi)*f0/theta)]);
            end
        end
    end
    if ~any([S.branches.stable]), add('text','Réponse fréquentielle non établie : aucune RdC retenue ne contient le cercle unité de façon certaine.'); end
end
if wants('impulsion')
    add('title','Réponse impulsionnelle');
    [~,info]=optionsEnonce(S.copy);
    limits=vertcat(S.branches.limits);
    [rows,branches]=inverseZ(H,info,false,S.copy,limits);
    S.rows=[S.rows rows];
    for k=1:numel(branches)
        branch=branches(k);
        S.answers{end+1}=['h[n]=' branch.formula];
        S.branches(k).formula=branch.formula; S.branches(k).copy=branch.copy; S.branches(k).sample=branch.sample;
    end
    S.copies=arrayfun(@(b) ['h[n]=' b.copy],S.branches,'UniformOutput',false);
end
if wants('difference')
    if infty
        if any(~strcmp({S.branches.support},'causal')), add('text','La relation entrée-sortie seule ne fixe pas le support : la RdC reste nécessaire pour choisir sa réalisation.'); end
        T=conversionRecurrenceZ(S.copy,'conversion');
        S.recurrenceCopy=T.copy;
        S.rows=[S.rows T.rows]; S.answers=[S.answers T.answers];
    else
        add('text','Le transfert comporte une avance : l’équation aux différences fait intervenir des échantillons futurs.');
        N=expand(G*prod([sym(1) z-Z])); D=expand(prod([sym(1) z-P]));
        [lhs,lhsCopy]=suitePolynome(D,z,'y',numel(P));
        [rhs,rhsCopy]=suitePolynome(N,z,'x',numel(P));
        result=[lhs '=' rhs]; S.recurrenceCopy=[lhsCopy '=' rhsCopy];
        add('eq',result); S.answers{end+1}=result;
    end
end
if isempty(S.answers), S.answers={'\text{Diagramme des pôles, zéros et RdC}'}; end
    function add(kind,content), S.rows{end+1}={kind,content}; end
end
function V=lireListe(raw)
V=reshape(sym([]),1,0); if isempty(raw), return; end
for item=strsplit(raw,',')
    x=expressionRationnelleZ(strtrim(item{1}));
    assert(isscalar(x),'Chaque coordonnée doit être scalaire.');
    if isempty(symvar(x)), assert(isfinite(double(x)),'Coordonnée non finie.'); end
    V(end+1)=x;
end
end
function yes=match(raw,bound)
yes=isempty(raw) || isAlways(expressionRationnelleZ(raw)==bound,'Unknown','false');
end

function [r,m]=groupes(V)
r=reshape(sym([]),1,0); m=[];
for v=V
    j=[]; if ~isempty(r), j=find(isAlways(r==v,'Unknown','false'),1); end
    if isempty(j), r(end+1)=v; m(end+1)=1; else, m(j)=m(j)+1; end
end
end
function [t,copy]=suitePolynome(poly,z,signal,shift)
[c,p]=coeffs(poly,z); terms=cell(1,numel(c)); plain=terms;
for k=1:numel(c)
    d=double(polynomialDegree(p(k),z))-shift;
    index='n'; if d~=0, index=sprintf('n%+d',d); end
    terms{k}=['(' latexCalcul(c(k)) ')' signal '[' index ']'];
    plain{k}=['(' char(c(k)) ')*' signal '[' index ']'];
end
t=strjoin(terms,'+'); copy=strjoin(plain,'+');
end
function restaurer(v,a)
assume(v,'clear'); if ~isempty(a), assumeAlso(a); end
end
