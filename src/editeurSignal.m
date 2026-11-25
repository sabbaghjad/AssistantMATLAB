function editeurSignal(parent,initial,commit,resolve)
% Le champ d'expression et l'aperçu décrivent le même signal.
fig=uifigure('Name','Dessiner le signal','Position',[160 120 900 610]);
g=uigridlayout(fig,[6 4]); g.RowHeight={34,32,'1x',35,35,35}; g.ColumnWidth={'1x','1x','1x','1x'};
shape=uidropdown(g,'Items',{'Rectangle','Triangle','Échelon','Dirac','Pente'});
first=uieditfield(g,'numeric','Value',-5,'Tooltip','Début ou position (s)');
last=uieditfield(g,'numeric','Value',-2,'Tooltip','Fin (s)');
amplitude=uieditfield(g,'numeric','Value',-1,'Tooltip','Amplitude, poids ou valeur finale');
uilabel(g,'Text','Forme'); uilabel(g,'Text','Début ou position (s)');
endLabel=uilabel(g,'Text','Fin (s)'); ampLabel=uilabel(g,'Text','Amplitude');
ax=uiaxes(g); ax.Layout.Row=3; ax.Layout.Column=[1 4];
entry=uieditfield(g,'text','Tag','expressionDessinee','Value',initial,'ValueChangedFcn',@preview);
entry.Layout.Row=4; entry.Layout.Column=[1 4];
uibutton(g,'Text','Ajouter la forme','ButtonPushedFcn',@append);
uibutton(g,'Text','Transformer le signal','ButtonPushedFcn',@transform);
uibutton(g,'Text','Effacer le dessin','ButtonPushedFcn',@clearSignal);
uibutton(g,'Text','Résoudre','ButtonPushedFcn',@apply);
periodLabel=uilabel(g,'Text','Période (s) · 0 pour un motif isolé');
periodLabel.Layout.Column=[1 2];
periodField=uieditfield(g,'numeric','Tag','periodeMotif','Limits',[0 Inf],'Value',0,'ValueChangedFcn',@repeatMotif);
periodField.Layout.Column=[3 4];
suffix=regexp(initial,';\s*T\s*=\s*([^;]+)','tokens','once');
if ~isempty(suffix), periodField.Value=str2double(suffix{1}); end
shape.ValueChangedFcn=@labels;
preview([],[]);

    function labels(~,~)
        bounded=ismember(shape.Value,{'Rectangle','Triangle','Pente'});
        last.Enable=bounded; endLabel.Enable=bounded;
        switch shape.Value
            case 'Dirac', ampLabel.Text='Poids du Dirac';
            case 'Pente', ampLabel.Text='Valeur finale (départ à 0)';
            otherwise, ampLabel.Text='Amplitude';
        end
    end
    function append(~,~)
        try
            if ~isempty(regexp(entry.Value,';\s*a\s*=','once'))
                error('Ajouter les formes au signal de base avant sa transformation.');
            end
            term=formeSignal(shape.Value,first.Value,last.Value,amplitude.Value);
            old=strtrim(char(extractBefore(string(entry.Value)+";",";")));
            if isempty(old), entry.Value=term;
            elseif startsWith(term,'-'), entry.Value=[old term];
            else, entry.Value=[old '+' term]; end
            if periodField.Value>0, repeatMotif([],[]); else, preview([],[]); end
        catch err
            uialert(fig,err.message,'Forme');
        end
    end
    function transform(~,~)
        if isempty(strtrim(entry.Value)), return; end
        v=inputdlg({'Amplitude A','Échelle b','Retard t₀ (s)'}, ...
            'y(t) = A x(b(t−t₀))',1,{'1','1','0'});
        if isempty(v), return; end
        values=str2double(v);
        if any(~isfinite(values)) || values(2)==0
            uialert(fig,'Entrer des valeurs finies avec b différent de zéro.','Paramètres');
            return
        end
        base=extractBefore(string(entry.Value)+";",";");
        entry.Value=sprintf('%s; a=%.15g,b=%.15g,c=%.15g',char(base),values(1),values(2),-values(2)*values(3));
        repeatMotif([],[]);
    end
    function clearSignal(~,~)
        entry.Value=''; periodField.Value=0; preview([],[]);
    end
    function repeatMotif(~,~)
        base=string(regexprep(entry.Value,';\s*T\s*=[^;]*',''));
        if periodField.Value>0 && strlength(strtrim(base))>0
            entry.Value=sprintf('%s; T=%.15g',char(base),periodField.Value);
        else
            entry.Value=char(base);
        end
        preview([],[]);
    end
    function preview(~,~)
        cla(ax); xlabel(ax,'t (s)'); ylabel(ax,'Amplitude'); grid(ax,'on');
        if isempty(strtrim(entry.Value)), return; end
        try
            if isempty(regexp(entry.Value,';\s*T\s*=','once'))
                [~,~,data]=fourierSignalDessine(entry.Value);
            else
                [~,~,data]=fourierPeriodisation(entry.Value);
                data.impulses=[];
            end
            plot(ax,data.time(1,:),data.time(2,:));
            if ~isempty(data.impulses)
                hold(ax,'on');
                stem(ax,data.impulses(:,1),data.impulses(:,2),'filled');
                hold(ax,'off');
            end
            title(ax,'Aperçu du signal');
        catch err
            title(ax,err.message,'Interpreter','none');
        end
    end
    function apply(~,~)
        if isempty(strtrim(entry.Value)), return; end
        try
            if isempty(regexp(entry.Value,';\s*T\s*=','once'))
                fourierSignalDessine(entry.Value);
            else
                fourierPeriodisation(entry.Value);
            end
            commit(entry.Value);
            delete(fig);
            if isvalid(parent), resolve([],[]); end
        catch err
            uialert(fig,err.message,'Signal');
        end
    end
end
