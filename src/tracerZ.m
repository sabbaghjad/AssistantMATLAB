function tracerZ(ax,carte,S,k,grandeur,updateMap)
if nargin<6, updateMap=true; end
B=S.branches(k); cla(ax,'reset');
styleAxes(ax);
if updateMap, cla(carte,'reset'); styleAxes(carte); end
sequenceName='x[n]';
if isfield(S,'sequenceName'), sequenceName=S.sequenceName; end
if ~isempty(B.sample)
try
    y=B.sample(S.n);
    switch grandeur
        case 'Partie réelle', values=real(y);
        case 'Partie imaginaire', values=imag(y);
        case 'Module', values=abs(y);
        case 'Phase (rad)', values=angle(y);
    end
    stem(ax,S.n,values,'filled'); xlabel(ax,'n'); ylabel(ax,sequenceName);
    grid(ax,'on'); title(ax,grandeur);
catch
    title(ax,'Indiquer les paramètres numériques avec trace=nom=valeur.');
end
else
    title(ax,'Réponse impulsionnelle non demandée.');
end
if ~updateMap, return; end
if isfield(S,'mapRequested') && ~S.mapRequested
    title(carte,'Diagramme non demandé.'); return
end
if ~isfield(S,'maps')
    title(carte,'La RdC de Y(z) est indiquée dans Démarche.');
    return
end
if ~S.maps
    title(carte,'Carte numérique : préciser les paramètres de tracé.'); return
end
mapName='';
if isfield(S,'rocCarte')
    B=S.rocCarte{k};
    mapName='H(z)\quad ';
end
bounds=[];
if ~isempty(B), bounds=B.bounds; end
r=1.35*max([1; abs(S.poles(:)); abs(S.zeros(:)); bounds(isfinite(bounds)).']);
t=linspace(0,2*pi,361);
hold(carte,'on');
if ~isempty(bounds)
    lo=bounds(1); hi=min(bounds(2),sqrt(2)*r);
    patch(carte,[hi*cos(t) lo*cos(fliplr(t))],[hi*sin(t) lo*sin(fliplr(t))], ...
        [.77 .87 1],'EdgeColor','none','DisplayName','RdC');
    for v=bounds(bounds>0 & isfinite(bounds))
        plot(carte,v*cos(t),v*sin(t),'--','Color',[.25 .35 .5],'DisplayName','Frontière exclue');
    end
end
plot(carte,cos(t),sin(t),'Color',[0 .55 .17],'LineWidth',1.6,'DisplayName','Cercle unité');
groups={S.zeros,'o','Zéros';S.poles,'x','Pôles'};
for j=1:2
    points=groups{j,1}; if isempty(points), continue; end
    plot(carte,real(points),imag(points),groups{j,2},'MarkerSize',9,'LineWidth',1.6,'DisplayName',groups{j,3});
    coordinates=S.coordonnees{j};
    for coordinate=unique(coordinates(:)).'
        v=double(coordinate);
        count=sum(points==v); label=notationCours(latexCalcul(coordinate));
        if count>1, label=[label '\ (\times ' num2str(count) ')']; end
        text(carte,real(v),imag(v),['$\ ' label '$'],'Interpreter','latex','VerticalAlignment','bottom','FontSize',10);
    end
end
if isfield(S,'evaluationPoints') && ~isempty(S.evaluationPoints)
    pts=double(S.evaluationPoints);
    plot(carte,real(pts),imag(pts),'s','Color',[.85 .36 .1],'MarkerSize',6,'DisplayName','Points d’évaluation');
    if isscalar(pts)
        for root=[reshape(S.zeros,1,[]) reshape(S.poles,1,[])]
            plot(carte,real([root pts]),imag([root pts]),':','Color',[.85 .36 .1],'HandleVisibility','off');
        end
    end
end
axis(carte,'equal'); xlim(carte,[-r r]); ylim(carte,[-r r]);
xlabel(carte,'Re(z)'); ylabel(carte,'Im(z)'); grid(carte,'on');
if isempty(B), label='\mathrm{RdC\ ind\acute{e}termin\acute{e}e}'; else, label=B.displayLabel; end
title(carte,['$' mapName notationCours(label) '$'],'Interpreter','latex');
legend(carte,'Location','best'); hold(carte,'off');
end
