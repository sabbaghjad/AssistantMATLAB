function S=reponseFrequentielle(input,notion,draw,notch,geometry,knownRoots,concise)
% Réponse fréquentielle dans les conventions du cours.
if nargin<4, notch=false; end
if nargin<5, geometry=false; end
if nargin<6, knownRoots={}; end
if nargin<7, concise=false; end
[raw,info,points,Fe,formal,f0,G]=lireSaisie(input,notion,notch);
w=sym('omega','real'); j=sym(1i);
if strcmp(notion,'Fourier')
    S=spectreReponse(raw,info,w,draw);
    return
end
discrete=strcmp(notion,'Z');
compact=discrete && ~notch;
if discrete
    v=sym('z'); axisValue=sym(1); left=sym(0); locus=exp(j*w);
    domainLabel='z'; substitution='z=e^{j\Omega}'; criterion='r_{\min}<1<r_{\max}';
    freqName='H(e^{j\Omega})'; xLabel='Ω (rad/échantillon)';
else
    v=sym('s'); axisValue=sym(0); left=-sym(inf); locus=j*w;
    domainLabel='s'; substitution='s=j\omega'; criterion='\sigma_{\min}<0<\sigma_{\max}';
    freqName='H(j\omega)'; xLabel='ω (rad/s)';
end
if notch
    [H,R,zeroMultiplicity,textH,copyH,designRows,omega0]=construireCoupeBande(Fe,f0,v,j,G);
    if isempty(points), points=unique([sym(0) f0 Fe/2]); end
else
    assert(~contains(raw,';'),'Indiquer une fonction de transfert suivie des options.');
    raw=regexprep(raw,'^H\([sz]\)\s*=\s*','');
    if discrete, raw=regexprep(raw,'\<q\>','(1/z)'); end
    if numel(knownRoots)>=3, H=knownRoots{3};
    else, H=simplifyFraction(expressionSpectrale(raw,v,info.parameters,domainLabel)); end
    assert(isscalar(H),'Indiquer une fonction de transfert scalaire.');
    parameters=setdiff(symvar(H),v);
    conditions=cell(size(info.conditions));
    for k=1:numel(conditions)
        conditions{k}=expressionSpectrale(info.conditions{k},v,info.parameters,domainLabel);
        assert(~has(conditions{k},v),'Une condition doit porter sur les paramètres.');
        parameters=union(parameters,symvar(conditions{k}));
    end
    original=arrayfun(@(p) assumptions(p),parameters,'UniformOutput',false);
    cleanup=onCleanup(@() restaurer(parameters,original));
    for k=1:numel(conditions)
        assumeAlso(conditions{k});
    end
    if isempty(knownRoots), [R,zeroMultiplicity]=racinesLaplace(H,v,false);
    else, R=knownRoots{1}; zeroMultiplicity=knownRoots{2}; end
    assert(R.rational,'Indiquer une fonction de transfert rationnelle.');
    if discrete
        delay=sym('q');
        textH=['H(z)=' fractionZParPuissances(subs(H,v,1/delay),delay,true)];
    else
        textH=['H(s)=' latexCalcul(H)];
    end
    designRows={};
end
branch=examinerRdC(R,H,v,left,axisValue,info,discrete);
S=struct('rows',{{}},'answers',{{}},'copy','','plots',{{}},'status',branch.status, ...
    'values',sym([]),'frequencies',sym([]),'response',sym([]),'bounds',branch.bounds);
S.rows=[designRows {{'title','Fonction de transfert réduite'},{'eq',textH}, ...
    {'title','Région de convergence'},{'eq',criterion},{'text',branch.message}}];
if compact && branch.status==1
    S.rows=S.rows(1:numel(designRows)+2);
elseif ~isempty(branch.bounds)
    [lo,roundedLo]=latexCalcul(branch.bounds(1));
    [hi,roundedHi]=latexCalcul(branch.bounds(2));
    if roundedLo, lo=latex(branch.bounds(1)); end
    if roundedHi, hi=latex(branch.bounds(2)); end
    S.rows{end+1}={'eq',['R=\left(' lo ',' hi '\right)']};
end
if branch.status~=1 && ~formal
    S.answers={textH,['\text{' branch.summary '}']};
    S.copy=['H(' domainLabel ')=' char(H)];
    return
end
if branch.status~=1
    S.rows{end+1}={'text','Évaluation algébrique formelle. La convergence de la transformée n’est pas établie pour la réalisation retenue.'};
end
F=subs(H,v,locus);
if compact
    % Réutiliser la forme développée en z^-1 déjà affichée.
    % Chaque puissance devient directement une exponentielle, sans facteur superflu.
    formula=[freqName '=' exponentiellesZ(textH(6:end))];
else
    formula=[freqName '=' latexCalcul(F)];
end
S.response=F;
if compact
    S.rows=[S.rows {{'eq',substitution},{'eq',formula}}];
else
    S.rows=[S.rows etapeCalcul('Évaluation sur le lieu fréquentiel',{substitution},{},{formula})];
end
S.answers={formula};
if geometry && discrete && ~compact
    S.magnitude=abs(F); S.phase=angle(F);
    expressions={['|H(e^{j\Omega})|=' latexCalcul(S.magnitude)], ...
        ['\arg H(e^{j\Omega})=' latexCalcul(S.phase) '\quad(\mathrm{rad})']};
    S.answers=[S.answers expressions];
    S.rows=[S.rows cellfun(@(e) {'eq',e},expressions,'UniformOutput',false)];
end
if branch.status~=1, S.answers{end+1}='\text{Évaluation algébrique formelle}'; end
S.copy=[freqName '=' char(F)];
if notch
    S.answers=[{textH} S.answers];
    S.copy=copyH;
end
conversion=sym(1);
if ~isempty(Fe)
    conversion=2*sym(pi)/Fe;
    xLabel='f (Hz)';
    S.rows{end+1}={'eq','\Omega=2\pi f/F_e'};
end
if discrete && isempty(points), points=[0 sym(pi)/2 sym(pi)]/conversion; end
if discrete && ~compact
    S.rows=[S.rows etapeCalcul('Lecture géométrique', ...
        {'|H(e^{j\Omega})|=|K|\frac{\prod_i|e^{j\Omega}-z_i|}{\prod_i|e^{j\Omega}-p_i|}'},{},{})];
    if isempty(points), points=[0 sym(pi)/2 sym(pi)]/conversion; end
    [N,D]=numden(H);
    if ~isequal(H,sym(0))
        K=leading(N,v)/leading(D,v);
        S.rows{end+1}={'eq',['K=' latexCalcul(K) ',\quad z_i=' listeRacines(R.zeros,zeroMultiplicity) ...
            ',\quad p_i=' listeRacines(R.poles,R.multiplicity)]};
    end
end
pointStart=numel(S.rows)+1;
if ~isempty(points)
    if discrete
        assert(all(isAlways(abs(conversion*points)<=sym(pi),'Unknown','false')), ...
            'Choisir des valeurs dans la bande de Nyquist.');
    else
        assert(all(isAlways(points>=0,'Unknown','false')),'Les pulsations doivent être positives ou nulles.');
    end
    [N,D]=numden(H);
    S.rows{end+1}={'title','Valeurs aux fréquences choisies'};
    S.frequencies=points;
    if geometry && discrete, S.evaluationPoints=exp(j*conversion*points); end
    S.values=sym(nan(size(points)));
    for k=1:numel(points)
        if notch && isAlways(abs(points(k))==f0,'Unknown','false')
            value=sym(0); % La construction place un zéro exactement à cette fréquence.
        else
            where=subs(locus,w,conversion*points(k));
            valDen=subs(D,v,where);
            if isAlways(valDen==0,'Unknown','false')
                S.rows{end+1}={'text',['Point ' char(points(k)) ' : pôle, valeur indéfinie.']};
                continue
            end
            value=simplify(subs(N,v,where)/valDen);
        end
        if geometry && discrete && ~compact && ~isequal(H,sym(0))
            point=where;
            dz=repeatRoots(R.zeros,zeroMultiplicity); dp=repeatRoots(R.poles,R.multiplicity);
            if ~isempty(dz), dz=point-dz; end
            if ~isempty(dp), dp=point-dp; end
            S.rows{end+1}={'eq',['\Omega=' latexCalcul(conversion*points(k)) ',\quad z_0=e^{j\Omega}=' latexCalcul(point)]};
            for m=1:numel(dz)
                S.rows{end+1}={'eq',[sprintf('v_{z,%d}=',m) latexCalcul(dz(m)) ',\quad d=' latexCalcul(abs(dz(m))) ',\quad \theta=' angleGeometrie(dz(m))]};
            end
            for m=1:numel(dp)
                S.rows{end+1}={'eq',[sprintf('v_{p,%d}=',m) latexCalcul(dp(m)) ',\quad d=' latexCalcul(abs(dp(m))) ',\quad \theta=' angleGeometrie(dp(m))]};
            end
            S.rows{end+1}={'eq',['|H|=|K|\frac{\prod d_z}{\prod d_p}=' latexCalcul(abs(K)) '\frac{' latexCalcul(prod([sym(1) abs(dz)])) '}{' latexCalcul(prod([sym(1) abs(dp)])) '}=' latexCalcul(abs(value))]};
            if ~isAlways(value==0,'Unknown','false')
                S.rows{end+1}={'eq',['\angle H=\arg K+\sum\theta_z-\sum\theta_p=' latexCalcul((angle(K)+sum([sym(0) angle(dz)])-sum([sym(0) angle(dp)]))*180/sym(pi)) '^\circ\pmod{360^\circ}']};
            else
                S.rows{end+1}={'text','Phase indéfinie au zéro de transmission.'};
            end
        end
        S.values(k)=value;
        if compact
            variable='\Omega'; if ~isempty(Fe), variable='f'; end
            at=[variable '=' latexCalcul(points(k)) ':\quad '];
            S.rows{end+1}={'eq',[at '|H|=' latexCalcul(abs(value))]};
            if isAlways(value==0,'Unknown','false')
                phaseText='\mathrm{indefinie}';
            else
                phaseText=[latexCalcul(angle(value)*180/sym(pi)) '^\circ'];
            end
            S.rows{end+1}={'eq',[at '\angle H=' phaseText]};
            continue
        end
        angleText='';
        if isAlways(value~=0,'Unknown','false')
            angleText=[',\quad \angle H=' latexCalcul(angle(value)*180/sym(pi)) '^\circ'];
        end
        dbText='';
        if isAlways(value~=0,'Unknown','false') && isempty(symvar(value))
            dbText=[',\quad G_{\rm dB}\approx ' decimalFrequentiel(20*log10(abs(double(value))))];
        elseif isAlways(value==0,'Unknown','false')
            dbText=',\quad G_{\rm dB}=-\infty';
        end
        S.rows{end+1}={'eq',[latexCalcul(points(k)) ':\quad H=' latexCalcul(value) ...
            ',\quad |H|=' latexCalcul(abs(value)) dbText angleText]};
    end
end
if concise, S.pointRows=S.rows(pointStart:end); end
if ~discrete && (draw || ~concise)
    [breaks,slopes,gain,originSlope]=donneesBode(H,R,zeroMultiplicity,v);
    if ~concise
        S.rows=[S.rows etapeCalcul('Diagramme de Bode', ...
            {'G_{\rm dB}=20\log_{10}|H(j\omega)|','\varphi=\arg H(j\omega)'},{}, ...
            {['\mathrm{Pente\ initiale}=' latexCalcul(originSlope) '\;\mathrm{dB/d\acute ecade}']})];
        for k=1:numel(breaks)
            S.rows{end+1}={'eq',['\omega_b=' latexCalcul(breaks(k)) ...
                ',\quad\Delta\mathrm{pente}=' latexCalcul(slopes(k)) '\;\mathrm{dB/d\acute ecade}']};
        end
    end
end
if ~draw, return; end
try
    plotH=H;
    for k=1:numel(info.plotValues)
        plotH=expressionSpectrale(char(plotH),v,info.plotValues(k),domainLabel);
    end
    assert(isempty(setdiff(symvar(plotH),v)), 'Donner les paramètres du tracé avec trace=.');
    if ~isequal(plotH,H)
        plotH=simplifyFraction(plotH);
        [R,zeroMultiplicity]=racinesLaplace(plotH,v,false);
        plotInfo=info;
        plotInfo.parameters=[info.parameters info.plotValues];
        plotBranch=examinerRdC(R,plotH,v,left,axisValue,plotInfo,discrete);
        assert(plotBranch.status==1 || formal,'Les valeurs de tracé ne donnent pas une réponse fréquentielle convergente.');
        if ~discrete, [breaks,slopes,gain,originSlope]=donneesBode(plotH,R,zeroMultiplicity,v); end
    end
    if discrete
        grid=linspace(0,pi,1001);
        logAxis=false;
    else
        corners=double(breaks);
        if isempty(corners), corners=1; end
        grid=logspace(log10(min(corners))-2,log10(max(corners))+2,1001);
        logAxis=true;
    end
    if ~isempty(info.plotRange)
        range=double(listeExacte(info.plotRange));
        assert(numel(range)==2 && all(isfinite(range)) && range(1)<range(2), ...
            'Indiquer un intervalle de tracé croissant.');
        if discrete
            range=range*double(conversion);
            assert(all(abs(range)<=pi),'Le tracé en Z doit rester dans la bande de Nyquist.');
            grid=linspace(range(1),range(2),1001);
        else
            assert(range(1)>0,'L’axe logarithmique exige une pulsation positive.');
            grid=logspace(log10(range(1)),log10(range(2)),1001);
        end
    end
    if notch
        targets=double([-omega0 omega0]);
        targets=targets(targets>=grid(1) & targets<=grid(end));
        grid=unique([grid targets]);
    end
    values=evaluerCourbe(plotH,R,zeroMultiplicity,v,grid,discrete);
    if notch, values(ismember(grid,targets))=0; end
    magnitude=abs(values); phase=angle(values)*180/pi;
    phase(magnitude==0)=NaN;
    x=grid/double(conversion);
    if discrete
        S.plots={courbe(x,magnitude,'Module',xLabel,'|H|',logAxis), ...
            courbe(x,phase,'Phase',xLabel,'Degrés',logAxis)};
    else
        db=20*log10(magnitude);
        asym=double(gain)+double(originSlope)*log10(grid);
        for k=1:numel(breaks)
            corner=double(breaks(k));
            asym=asym+double(slopes(k))*log10(max(grid/corner,1));
        end
        db(~isfinite(db))=NaN;
        p=courbe(x,db,'Gain de Bode',xLabel,'dB',logAxis);
        p.extra=asym;
        S.plots={p,courbe(x,phase,'Phase',xLabel,'Degrés',logAxis)};
    end
catch err
    S.rows{end+1}={'text',['Graphiques : ' err.message]};
    if concise, S.plotError=err.message; end
end
end

function [raw,info,points,Fe,formal,f0,G]=lireSaisie(input,notion,notch)
parts=strtrim(strsplit(char(input),';'));
if notch
    assert(strcmp(notion,'Z'),'La conception du coupe-bande est disponible en Z.');
    parts=[{''} parts];
end
keep=true(size(parts));
points=sym([]); Fe=sym([]); formal=false; f0=sym([]); G=sym(1); gainGiven=false;
for k=2:numel(parts)
    option=regexp(parts{k},'^(points|Fe|f0|G)\s*=\s*(.+)$','tokens','once');
    if strcmp(parts{k},'formelle')
        formal=true; keep(k)=false;
    elseif ~isempty(option) && (notch || ~ismember(option{1},{'f0','G'}))
        keep(k)=false;
        value=listeExacte(option{2});
        if strcmp(option{1},'points')
            assert(isempty(points),'Donner une seule liste de points.');
            points=value;
        elseif strcmp(option{1},'Fe')
            assert(isempty(Fe) && strcmp(notion,'Z') && isscalar(value) && isAlways(value>0), ...
                'Fe désigne une fréquence d’échantillonnage positive, en Z.');
            Fe=value;
        elseif strcmp(option{1},'G')
            assert(~gainGiven && isscalar(value) && isAlways(value~=0),'G doit être réel, fini et non nul.');
            G=value; gainGiven=true;
        else
            assert(isempty(f0) && isscalar(value),'Donner une seule fréquence à supprimer.');
            f0=value;
        end
    end
end
[raw,info]=optionsEnonce(strjoin(parts(keep),';'));
if notch
    assert(isempty(raw) && ~formal && all(cellfun(@isempty, ...
        {info.parameters,info.conditions,info.support,info.low,info.high,info.plotValues})), ...
        'Saisir Fe et f0, puis éventuellement points ou intervalle.');
    assert(~isempty(Fe) && ~isempty(f0),'Indiquer Fe et f0 en Hz, par exemple Fe=480; f0=60.');
    assert(isAlways(0<=f0 & f0<=Fe/2,'Unknown','false'), ...
        'La fréquence à supprimer doit être comprise entre 0 et Fe/2.');
    info.support='causal';
elseif strcmp(notion,'Fourier')
    assert(isempty(points) && isempty(Fe) && ~formal, ...
        'En Fourier, saisir H et X ou x. Les points se lisent sur le graphique.');
end
end

function [H,R,m,shown,copy,rows,omega0]=construireCoupeBande(Fe,f0,z,j,G)
omega0=2*sym(pi)*f0/Fe;
coeff=2*cos(omega0);
H=G*(1-coeff*z^(-1)+z^(-2));
R=struct('poles',sym(0),'multiplicity',2,'zeros',exp(j*[omega0 -omega0]));
m=[1 1];
if isAlways(f0==0 | 2*f0==Fe,'Unknown','false')
    R.zeros=R.zeros(1); m=2;
end
shown='H(z)=1'; copy=shown;
if ~isAlways(4*f0==Fe,'Unknown','false')
    signText='-';
    if isAlways(4*f0>Fe,'Unknown','false'), signText='+'; coeff=-coeff; end
    shown=[shown signText latex(coeff) 'z^{-1}'];
    copy=[copy signText '(' char(coeff) ')*z^-1'];
end
shown=[shown '+z^{-2}'];
copy=[copy '+z^-2'];
if ~isequal(G,sym(1))
    shown=['H(z)=' latexCalcul(G) '\left(' shown(6:end) '\right)'];
    copy=['H(z)=(' char(G) ')*(' copy(6:end) ')'];
end
rows=etapeCalcul('Conception du filtre coupe-bande', ...
    {'\Omega_0=2\pi f_0/F_e','z_{1,2}=e^{\pm j\Omega_0}'}, ...
    {['F_e=' latex(Fe) '\,\mathrm{Hz},\quad f_0=' latex(f0) '\,\mathrm{Hz},\quad \Omega_0=' latex(omega0)]}, ...
    {'H(z)=(1-e^{j\Omega_0}z^{-1})(1-e^{-j\Omega_0}z^{-1})', ...
     'H(z)=1-2\cos(\Omega_0)z^{-1}+z^{-2}'});
if ~isequal(G,sym(1))
    rows{end-1}={'eq','H(z)=G(1-e^{j\Omega_0}z^{-1})(1-e^{-j\Omega_0}z^{-1})'};
    rows{end}={'eq','H(z)=G(1-2\cos(\Omega_0)z^{-1}+z^{-2})'};
    rows{end+1}={'eq',shown};
end
end

function values=listeExacte(text)
parts=strsplit(text,',');
values=sym(zeros(1,numel(parts)));
for k=1:numel(parts)
    value=expressionRationnelleZ(strtrim(parts{k}));
    assert(isscalar(value) && isempty(symvar(value)) && isAlways(imag(value)==0) && ...
        isfinite(double(value)),'Chaque fréquence doit être un nombre réel fini.');
    values(k)=value;
end
end

function B=examinerRdC(R,H,v,left,axisValue,info,discrete)
right=sym(inf); poles=R.poles;
support=lower(regexprep(info.support,'\s+',''));
switch support
    case {'causale','n>=0','t>=0'}, support='causal';
    case {'anticausale','n<0','n<=-1','t<=0'}, support='anticausal';
    case {'bilatéral','bilatérale','bilaterale'}, support='bilateral';
end
assert(ismember(support,{'','causal','anticausal','bilateral'}),'Support inconnu.');
if discrete
    positions=abs(poles);
    positions=positions(~isAlways(positions==0,'Unknown','false'));
    [N,D]=numden(H);
    if strcmp(support,'causal')
        assert(isAlways(polynomialDegree(N,v)<=polynomialDegree(D,v),'Unknown','false'), ...
            'Cette fonction présente une avance incompatible avec le support causal demandé.');
    end
    if strcmp(support,'anticausal')
        assert(isAlways(subs(D,v,0)~=0 & subs(N,v,0)==0,'Unknown','false'), ...
            'Pour le support n<0, la branche intérieure doit donner une valeur nulle en z=0.');
    end
else
    positions=real(poles);
end
explicit=~isempty(info.low) || ~isempty(info.high);
bounds=sym([]);
if explicit
    bounds=[left right];
    inputs={info.low,info.high};
    for k=1:2
        if isempty(inputs{k}), continue; end
        bound=expressionSpectrale(inputs{k},v,info.parameters,char(v));
        assert(isscalar(bound) && isAlways(imag(bound)==0,'Unknown','false') && ...
            (isequal(bound,left) || isequal(bound,right) || any(isAlways(positions==bound,'Unknown','false'))), ...
            'Une borne finie doit coïncider avec une frontière de la RdC.');
        bounds(k)=bound;
    end
    assert(isAlways(bounds(1)<bounds(2),'Unknown','false') && ...
        all(isAlways(positions<=bounds(1) | positions>=bounds(2),'Unknown','false')), ...
        'La région indiquée est vide ou contient un pôle.');
elseif isempty(positions)
    bounds=[left right];
elseif strcmp(support,'causal')
    bounds=[max(positions) right];
elseif strcmp(support,'anticausal')
    bounds=[left min(positions)];
else
    below=isAlways(positions<axisValue,'Unknown','false');
    above=isAlways(positions>axisValue,'Unknown','false');
    if all(below | above), bounds=[max([left positions(below)]) min([right positions(above)])]; end
end
if ~isempty(bounds)
    if strcmp(support,'causal'), assert(isequal(bounds(2),right),'La région donnée est incompatible avec le support causal.'); end
    if strcmp(support,'anticausal'), assert(isequal(bounds(1),left),'La région donnée est incompatible avec le support anticausal.'); end
    if strcmp(support,'bilateral') && (isequal(bounds(1),left) || isequal(bounds(2),right))
        if explicit || numel(unique(positions))<2
            error('Aucune région bilatérale compatible avec les données.');
        end
        bounds=sym([]);
        B=struct('status',0,'bounds',bounds,'summary','Convergence non vérifiée', ...
            'message','La région contenant le lieu fréquentiel est unilatérale. Elle est exclue par le support bilatéral.');
        return
    end
    includes=bounds(1)<axisValue & axisValue<bounds(2);
else
    includes=sym(false);
end
if isempty(bounds) && ~any(isAlways(positions==axisValue,'Unknown','false'))
    status=-1; summary='Convergence indéterminée';
    message='Préciser la région de convergence ou les hypothèses sur les paramètres.';
elseif isAlways(includes,'Unknown','false')
    status=1; summary='Réponse fréquentielle définie';
    message='Le lieu fréquentiel entier appartient à cette région. La formule vaut pour cette branche.';
elseif isAlways(~includes,'Unknown','false')
    status=0; summary='Convergence non vérifiée';
    message='Le lieu fréquentiel entier doit appartenir à la région. La transformée ordinaire de la réponse ne converge pas pour cette réalisation.';
else
    status=-1; summary='Convergence indéterminée';
    message='Préciser les hypothèses nécessaires pour décider si le lieu appartient à la région.';
end
if ~discrete && R.improper && status==1
    message='Le lieu fréquentiel appartient à la région. Le quotient impropre contient des dérivées de Dirac et la réponse est au sens des distributions.';
end
B=struct('status',status,'bounds',bounds,'summary',summary,'message',message);
end

function [corners,slopes,gain,originSlope]=donneesBode(H,R,zeroMultiplicity,v)
[N,D]=numden(H);
if isequal(N,sym(0))
    corners=sym([]); slopes=sym([]); gain=-sym(inf); originSlope=sym(0);
    return
end
z=abs(repeatRoots(R.zeros,zeroMultiplicity));
p=abs(repeatRoots(R.poles,R.multiplicity));
z0=isAlways(z==0,'Unknown','false'); p0=isAlways(p==0,'Unknown','false');
z=z(~z0); p=p(~p0);
corners=unique([z p]); slopes=sym(zeros(size(corners)));
for k=1:numel(corners)
    slopes(k)=20*(nnz(isAlways(z==corners(k),'Unknown','false'))-nnz(isAlways(p==corners(k),'Unknown','false')));
end
gain=20*log(abs(leading(N,v)/leading(D,v))*prod(z)/prod(p))/log(sym(10));
originSlope=sym(20*(nnz(z0)-nnz(p0)));
end

function K=leading(P,v)
coeff=coeffs(P,v,'All'); K=coeff(1);
end

function roots=repeatRoots(roots,multiplicity)
if isempty(roots), roots=reshape(roots,1,0); else, roots=repelem(roots,multiplicity); end
end

function text=listeRacines(roots,multiplicity)
if isempty(roots), text='\varnothing'; else, text=latexCalcul(repeatRoots(roots,multiplicity)); end
end

function values=evaluerCourbe(H,R,zeroMultiplicity,v,grid,discrete)
[N,D]=numden(H);
if discrete
    locations=exp(1i*grid);
    locations(grid==0)=1; locations(abs(grid)==pi)=-1;
else
    locations=1i*grid;
end
numerator=double(leading(N,v))*ones(size(grid));
for k=1:numel(R.zeros)
    numerator=numerator.*(locations-double(R.zeros(k))).^zeroMultiplicity(k);
end
denominator=double(leading(D,v))*ones(size(grid));
for k=1:numel(R.poles)
    denominator=denominator.*(locations-double(R.poles(k))).^R.multiplicity(k);
end
values=numerator./denominator;
% Rétablir les points particuliers par substitution exacte si un facteur s'annule
% après conversion en double, notamment au voisinage de z=1.
for k=find((denominator==0 | numerator==0) & (grid==0 | abs(grid)==pi))
    if discrete
        point=1;
        if abs(grid(k))==pi, point=-1; end
    else
        point=0;
    end
    if isAlways(subs(D,v,point)~=0,'Unknown','false')
        values(k)=double(subs(H,v,point));
    end
end
values(~isfinite(values))=NaN;
end

function P=courbe(x,y,titleText,xLabel,yLabel,logAxis)
P=struct('x',x,'y',y,'title',titleText,'xlabel',xLabel,'ylabel',yLabel,'log',logAxis, ...
    'extra',[],'lines',[]);
end

function restaurer(variables,original)
for k=1:numel(variables)
    assume(variables(k),'clear');
    if ~isempty(original{k}), assumeAlso(original{k}); end
end
end

function t=angleGeometrie(v)
if isAlways(v==0,'Unknown','false'), t='\mathrm{indefinie}'; else, t=[latexCalcul(angle(v)*180/sym(pi)) '^\circ']; end
end

function text=exponentiellesZ(text)
% Remplacer uniquement les puissances produites par fractionZParPuissances.
[first,last,tokens]=regexp(text,'z\^\{(-?\d+)\}','start','end','tokens');
for k=numel(first):-1:1
    n=str2double(tokens{k}{1});
    if n==-1, coeff='-'; elseif n==1, coeff=''; else, coeff=num2str(n); end
    text=[text(1:first(k)-1) 'e^{' coeff 'j\Omega}' text(last(k)+1:end)];
end
end
