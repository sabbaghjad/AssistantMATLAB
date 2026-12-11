function tracerSchemaEquivalent(parent,schema)
% Dessiner uniquement les schémas demandés.
palette=paletteAssistant;
if isa(parent,'matlab.ui.control.UIAxes')
    ax=parent;
else
    layout=uigridlayout(parent,[1 1],'Padding',[6 6 6 6]);
    ax=uiaxes(layout);
end
cla(ax); axis(ax,'normal');
ax.XLim=[0 12]; ax.YLim=[-2.7 2.7]; ax.YDir='normal'; ax.Visible='off';
hold(ax,'on');
ink=palette.ink;
text(ax,.35,0,'$X$','Interpreter','latex','Color',ink,'FontSize',15);
text(ax,11.15,0,'$Y$','Interpreter','latex','Color',ink,'FontSize',15);
if isempty(schema.sign)
    wire(.85,0,4.05,0);
    block(4.05,3.9,schema.forward);
    wire(7.95,0,10.9,0);
else
    wire(.85,0,2.15,0);
    rectangle(ax,'Position',[2.15 -.23 .46 .46],'Curvature',[1 1],'EdgeColor',ink);
    text(ax,2.38,0,'+','HorizontalAlignment','center','Color',ink,'FontSize',12);
    wire(2.61,0,3.25,0);
    block(3.25,3.15,schema.forward);
    wire(6.4,0,7.8,0);
    block(7.8,2.2,schema.outside);
    wire(10,0,10.9,0);
    plot(ax,7.15,0,'.','Color',ink,'MarkerSize',16);
    plot(ax,[7.15 7.15 2.38],[0 -1.65 -1.65],'-','Color',ink);
    wire(2.38,-1.65,2.38,-.23);
    text(ax,4.85,-1.95,'Retour unitaire','HorizontalAlignment','center','Color',ink,'FontSize',12);
    signText='+';
    if strcmp(schema.sign,'+'), signText='−'; end
    text(ax,2.64,-.55,signText,'Color',ink,'FontSize',13);
end
    function block(x,w,label)
        rectangle(ax,'Position',[x -.45 w .9],'EdgeColor',palette.accent,'FaceColor',palette.soft);
        text(ax,x+w/2,0,['$' label '$'],'HorizontalAlignment','center', ...
            'Interpreter','latex','Color',ink,'FontSize',16);
    end
    function wire(x,y,xx,yy)
        plot(ax,[x xx],[y yy],'-','Color',ink);
        u=xx-x; v=yy-y; norm2=hypot(u,v);
        u=u/norm2; v=v/norm2;
        patch(ax,[xx xx-.16*u-.09*v xx-.16*u+.09*v], ...
            [yy yy-.16*v+.09*u yy-.16*v-.09*u],ink,'EdgeColor','none');
    end
end
