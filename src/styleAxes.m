function styleAxes(ax)
% Ne modifie ni les limites, ni les graduations, ni les données.
palette=paletteAssistant;
set(ax,'FontName',palette.font,'FontSize',11,'Color',palette.paper, ...
    'XColor',palette.muted,'YColor',palette.muted,'GridAlpha',.15, ...
    'LineWidth',.85,'ColorOrder',[.03 .43 .53;.76 .30 .18;.26 .33 .65;.26 .49 .33]);
end
