function tracerZ(ax,carte,S,k,grandeur)
B=S.branches(k); cla(ax,'reset'); cla(carte,'reset');
sequenceName='x[n]';
if isfield(S,'sequenceName'), sequenceName=S.sequenceName; end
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
if ~isfield(S,'maps')
    title(carte,'La RdC de Y(z) est indiquée dans Démarche.');
    return
end
if ~S.maps
    title(carte,'Carte numérique : préciser les paramètres de tracé.'); return
end
r=1.35*max([1; abs(S.poles(:)); abs(S.zeros(:)); B.bounds(isfinite(B.bounds)).']);
t=linspace(0,2*pi,361);
hold(carte,'on');
if ~isempty(B.bounds)
    lo=B.bounds(1); hi=min(B.bounds(2),sqrt(2)*r);
    patch(carte,[hi*cos(t) lo*cos(fliplr(t))],[hi*sin(t) lo*sin(fliplr(t))], ...
        [.77 .87 1],'EdgeColor','none','DisplayName','RdC');
    for v=B.bounds(B.bounds>0 & isfinite(B.bounds))
        plot(carte,v*cos(t),v*sin(t),'--','Color',[.25 .35 .5],'DisplayName','Frontière exclue');
    end
end
plot(carte,cos(t),sin(t),'Color',[0 .55 .17],'LineWidth',1.6,'DisplayName','Cercle unité');
groups={S.zeros,'o','Zéros';S.poles,'x','Pôles'};
for j=1:2
    points=groups{j,1}; if isempty(points), continue; end
    plot(carte,real(points),imag(points),groups{j,2},'MarkerSize',9,'LineWidth',1.6,'DisplayName',groups{j,3});
    for v=unique(points(:)).'
        count=sum(points==v); label=mat2str(v,5);
        if count>1, label=sprintf('%s (×%d)',label,count); end
        text(carte,real(v),imag(v),['  ' label],'VerticalAlignment','bottom','FontSize',10);
    end
end
axis(carte,'equal'); xlim(carte,[-r r]); ylim(carte,[-r r]);
xlabel(carte,'Re(z)'); ylabel(carte,'Im(z)'); grid(carte,'on');
title(carte,['$' B.label '$'],'Interpreter','latex');
legend(carte,'Location','best'); hold(carte,'off');
end
