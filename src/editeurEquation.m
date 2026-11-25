function editeurEquation(parent,insertExpression)
% Ouvrir l’éditeur visuel seulement à la demande.
htmlFile=fullfile(fileparts(mfilename('fullpath')),'equation_editor','editor.html');
if ~isfile(htmlFile)
    uialert(parent,'Le fichier de l’éditeur visuel est introuvable.','Éditeur d’équation');
    return
end

fig=uifigure('Name','Éditeur d’équation','Tag','visualEquationEditor', ...
    'WindowStyle','modal','Position',[160 120 640 500]);
layout=uigridlayout(fig,[1 1],'Padding',[0 0 0 0]);
uihtml(layout,'HTMLSource',htmlFile,'Tag','visualEquationHTML','DataChangedFcn',@receive);

    function receive(component,~)
        data=component.Data;
        if ~isstruct(data) || ~isfield(data,'action'), return; end
        switch data.action
            case 'insert'
                if ~isfield(data,'expression') || ~ischar(data.expression) || isempty(data.expression)
                    return
                end
                insertExpression(data.expression);
                delete(fig);
            case 'cancel'
                delete(fig);
        end
    end
end
