function [rows,curves,answers,copyText]=echantillonnerSpectre(source,rate,known,draw)
% Réplication du spectre d'un signal continu par un peigne temporel.
source=regexprep(strtrim(char(source)), ...
    '^[A-Za-z]\w*\s*\(\s*(?:w|omega)\s*\)\s*=\s*','');
rate=strtrim(char(rate));
w=sym('omega','real');
X=expressionSpectrale(source,w,known);
if isempty(rate)
    Te=sym('Te','positive');
    spacing=2*sym(pi)/Te;
else
    spacing=expressionSpectrale(rate,w,known);
end
if has(spacing,w) || isAlways(imag(spacing)~=0,'Unknown','false') || ...
        isAlways(spacing<=0,'Unknown','false')
    error('omegae doit être une pulsation réelle strictement positive, indépendante de omega.');
end
numericRate=isempty(symvar(spacing));
if numericRate && ~(isreal(double(spacing)) && isfinite(double(spacing)) && double(spacing)>0)
    error('omegae doit être une pulsation réelle strictement positive et finie.');
end

samplingRate=latexCalcul(spacing);
indexSymbol=sym('k','integer');
shifted=subs(X,w,w-indexSymbol*spacing);
gain=['\frac{' samplingRate '}{2\pi}'];
rateDefinition=['\omega_e=' samplingRate ',\quad T_e=\frac{2\pi}{\omega_e},\quad\omega_e>0'];
if isempty(rate)
    gain='\frac{1}{T_e}';
    rateDefinition='\omega_e=\frac{2\pi}{T_e},\quad T_e>0';
    shifted=subs(X,w,w-indexSymbol*sym('omega_e','positive'));
end
formula=['X_e(\omega)=' gain ...
    '\sum_{k=-\infty}^{\infty}\left[' latexCalcul(shifted) '\right]'];
rows=etapeCalcul('Train d’impulsion',{paireFourier('Train d’impulsion')}, ...
    {rateDefinition}, ...
    {'x_e(t)=x(t)\sum_{k=-\infty}^{\infty}\delta(t-kT_e)'});
rows=[rows etapeCalcul('Multiplication',{paireFourier('Multiplication')},{}, ...
    {'X_e(\omega)=\frac{1}{T_e}\sum_{k=-\infty}^{\infty}X(\omega-k\omega_e)',formula})];
answers={formula};
if ~isempty(known)
    triangle=regexp(source,'^(?<prefix>.*)trian\((?:omega|w),(?<width>.+)\)$','names','once');
    if isempty(triangle) || (~isempty(triangle.prefix) && ~endsWith(triangle.prefix,'*'))
        source=char(X);
    else
        gain=sym(1);
        if ~isempty(triangle.prefix), gain=expressionSpectrale(triangle.prefix(1:end-1),w,known); end
        width=expressionSpectrale(triangle.width,w,known);
        source=['(' char(gain) ')*trian(omega,' char(width) ')'];
    end
end
copyText=['repliquesSpectre(' source ',' char(spacing) ')'];
curves=struct('w',{},'y',{},'title',{},'xLabel',{},'yLabel',{},'discrete',{});
if ~draw, return; end
free=setdiff(symvar([X spacing]),w);
illustrative=~isempty(free);
nodes=findSymType(X,'dirac');
if ~isempty(nodes)
    if illustrative
        rows{end+1}={'text','Pour tracer les raies, donne des valeurs numériques aux paramètres et à omegae.'};
    else
        try
            curves=tracerRaies(X,w,nodes,spacing);
        catch err
            rows{end+1}={'text',['Graphique : ' err.message]};
        end
    end
    return
end
plotX=X;
plotSpacing=spacing;
if illustrative
    typical=sym(ones(size(free)));
    for n=1:numel(free)
        if strcmp(char(free(n)),'Te'), typical(n)=sym(pi)/2; end
    end
    plotX=subs(X,free,typical);
    plotSpacing=subs(spacing,free,typical);
end
step=double(plotSpacing);
if ~(isreal(step) && isfinite(step) && step>0)
    rows{end+1}={'text','Les valeurs choisies pour l’aperçu ne donnent pas une pulsation positive et finie.'};
    return
end
if illustrative
    centers=(-1:1)*step;
    halfWidth=step;
    triangle=regexp(source,'(?:^|\*)trian(?:gle)?\(\s*(?:omega|w)\s*,([^,()]+)\)$','tokens','once');
    if ~isempty(triangle)
        width=expressionSpectrale(triangle{1},w,known);
        halfWidth=double(subs(width,free,typical))/2;
    end
    try
        fn=matlabFunction(plotX,'Vars',w);
        localGrid=linspace(-halfWidth,halfWidth,401);
        profile=arrayfun(fn,localGrid)*step/(2*pi);
        for k=find(~isfinite(profile))
            profile(k)=step/(2*pi)*double(limit(plotX,w,localGrid(k)));
        end
        complexProfile=~isreal(profile);
        if complexProfile, profile=abs(profile); end
        peak=max(abs(profile(isfinite(profile))));
        if isempty(peak) || peak==0, peak=1; end
        grid=localGrid(:)+centers;
        values=repmat(profile(:)/peak,1,3);
        tickValues=centers;
        tickLabels={'$-\omega_e$','$0$','$\omega_e$'};
        if ~isempty(triangle) && ~isempty(rate)
            edges=[centers-halfWidth centers+halfWidth 0 centers];
            symbolic=[(-1:1)*spacing-width/2 (-1:1)*spacing+width/2 sym(0) (-1:1)*spacing];
            [tickValues,indices]=uniquetol(edges,1e-10);
            tickLabels=arrayfun(@(k) ['$' latexCalcul(simplify(symbolic(k))) '$'],indices,'UniformOutput',false);
        end
        height='';
        if ~isempty(triangle) && ~complexProfile && isAlways(subs(X,w,0)>0,'Unknown','false')
            height=['$\frac{' latexCalcul(subs(X,w,0)) '}{T_e}$'];
        end
        sketch=struct('ticks',tickValues,'labels',{tickLabels},'height',height,'centers',centers);
        label='Répliques de X_e(ω) · schéma';
        if complexProfile, label='Module des répliques · schéma'; end
        curves=struct('w',grid,'y',values,'title',label,'xLabel',sketch,'yLabel','','discrete',false);
        rows{end+1}={'text','Le croquis montre trois répliques séparées. Lorsque l’espacement ou les paramètres restent libres, leur géométrie est indicative.'};
    catch err
        rows{end+1}={'text',['Graphique : ' err.message]};
    end
    return
end
grid=linspace(-2*step,2*step,801);
try
    fn=matlabFunction(plotX,'Vars',w);
    values=zeros(size(grid));
    for k=-128:128
        shiftedGrid=grid-k*step;
        samples=arrayfun(fn,shiftedGrid);
        for index=find(~isfinite(samples))
            samples(index)=double(limit(plotX,w,shiftedGrid(index)));
        end
        values=values+samples;
    end
catch err
    rows{end+1}={'text',['Graphique : ' err.message]};
    return
end
values=step/(2*pi)*values;
label='Spectre échantillonné';
if ~isreal(values), values=abs(values); label=['Module du ' lower(label)]; end
xLabel='ω (rad/s)'; yLabel='Amplitude';
curves=struct('w',grid,'y',values,'title',label,'xLabel',xLabel,'yLabel',yLabel,'discrete',false);
rows{end+1}={'text','Le tracé approxime la somme avec les copies k = −128 à 128. La formule donne la somme complète lorsqu’elle converge.'};
end

function curve=tracerRaies(X,w,nodes,spacing)
% Replier dans une période, additionner les poids complexes, puis répéter.
positions=sym([]);
weights=sym([]);
residual=expand(X);
lineWeight=sym('poidsRaie');
for node=reshape(nodes,1,[])
    args=children(node);
    argument=args{end};
    slope=diff(argument,w);
    if numel(args)~=1 || has(slope,w) || isAlways(slope==0) || ~isreal(double(slope))
        error('Le tracé des raies exige des Dirac avec un argument affine réel.');
    end
    coefficient=diff(subs(residual,node,lineWeight),lineWeight);
    if has(coefficient,lineWeight) || ~isempty(findSymType(coefficient,'dirac'))
        error('Le tracé attend une somme de Dirac pondérés.');
    end
    residual=subs(residual,node,0);
    center=simplify(-subs(argument,w,0)/slope);
    folded=simplify(center-spacing*floor(center/spacing+sym(1)/2));
    weight=simplify(subs(coefficient,w,center)/abs(slope)*spacing/(2*sym(pi)));
    index=[];
    if ~isempty(positions), index=find(isAlways(positions==folded,'Unknown','false'),1); end
    if isempty(index)
        positions(end+1)=folded; %#ok<AGROW>
        weights(end+1)=weight; %#ok<AGROW>
    else
        weights(index)=simplify(weights(index)+weight);
    end
end
if ~isAlways(simplify(residual)==0,'Unknown','false')
    error('Le tracé des spectres combinant des raies et une partie continue est indisponible.');
end
keep=~isAlways(weights==0,'Unknown','false');
grid=reshape(double(positions(keep)),1,[])+(-2:2)'*double(spacing);
values=repmat(reshape(double(weights(keep)),1,[]),5,1);
if any(~isfinite(grid),'all') || any(~isfinite(values),'all')
    error('Les positions et les poids des raies doivent être finis.');
end
inside=abs(grid)<=2*double(spacing);
[grid,order]=sort(grid(inside));
values=values(inside);
values=values(order);
label='Poids des raies';
if ~isreal(values)
    label='Module des poids des raies';
    values=abs(values);
end
curve=struct('w',grid,'y',values,'title','Spectre échantillonné à raies', ...
    'xLabel','ω (rad/s)','yLabel',label,'discrete',true);
end
