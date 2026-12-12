function figureUI = Version2
% Interface native et hors ligne pour les transformées d’ELE-265.

    palette=paletteAssistant;
    screen=get(groot,'ScreenSize');
    width=min(1360,max(640,screen(3)-64));
    height=min(840,max(480,screen(4)-104));
    figureUI=uifigure('Name','AssistantMATLAB','Position', ...
        [screen(1)+round((screen(3)-width)/2) screen(2)+round((screen(4)-height)/2) width height], ...
        'Color',palette.canvas,'AutoResizeChildren','off');
    main=uigridlayout(figureUI,[2 2],'BackgroundColor',palette.canvas, ...
        'ColumnWidth',{300,'1x'},'RowHeight',{62,'1x'}, ...
        'Padding',[14 14 14 14],'ColumnSpacing',12,'RowSpacing',12);

    header=uigridlayout(main,[1 3],'ColumnWidth',{'1x',210,140}, ...
        'Padding',[18 9 12 9],'BackgroundColor',palette.header);
    header.Layout.Row=1; header.Layout.Column=[1 2];
    brand=uigridlayout(header,[2 1],'RowHeight',{26,18},'RowSpacing',0, ...
        'Padding',[0 0 0 0],'BackgroundColor',palette.header);
    brand.Layout.Column=1;
    uilabel(brand,'Text','AssistantMATLAB','FontName',palette.font, ...
        'FontSize',22,'FontWeight','bold','FontColor',[1 1 1]);
    uilabel(brand,'Text','Signaux et systèmes · ELE-265','FontName',palette.font, ...
        'FontSize',12,'FontColor',palette.headerMuted);
    context=uilabel(header,'HorizontalAlignment','right','FontName',palette.font, ...
        'FontSize',12,'FontColor',palette.headerMuted);
    context.Layout.Column=2;
    actions=uigridlayout(header,[3 1],'RowHeight',{'1x',30,'1x'}, ...
        'Padding',[0 0 0 0],'RowSpacing',0,'BackgroundColor',palette.header);
    actions.Layout.Row=1; actions.Layout.Column=3;
    toggle=uibutton(actions,'Text','Replier la saisie','Tag','toggleSaisie', ...
        'Tooltip','Agrandir l’espace des résultats','ButtonPushedFcn',@toggleInput);
    toggle.Layout.Row=2; toggle.Layout.Column=1;

    inputPanel=uipanel(main,'BorderType','none','BackgroundColor',palette.paper);
    inputPanel.Layout.Row=2; inputPanel.Layout.Column=1;
    resultPanel=uipanel(main,'BorderType','none','BackgroundColor',palette.paper);
    resultPanel.Layout.Row=2; resultPanel.Layout.Column=2;
    config=uigridlayout(inputPanel,[2 1],'RowHeight',{28,'1x'},'RowSpacing',2, ...
        'Padding',[14 12 14 10],'BackgroundColor',palette.paper);
    uilabel(config,'Text','Configuration','FontName',palette.font,'FontSize',18, ...
        'FontWeight','bold','FontColor',palette.ink);
    left=uigridlayout(config,[15 1],'BackgroundColor',palette.paper);
    left.RowHeight={18,32,18,32,0,20,43,32,0,29,0,41,26,27,'1x'};
    left.Padding=[0 2 0 1];
    left.Scrollable='on';
    left.RowSpacing=5;
    fieldLabel(left,'Notion');
    modeBox = uidropdown(left,'Items',{'Fourier','Laplace','Z'}, ...
        'Value','Fourier','ValueChangedFcn',@updateHints);
    fieldLabel(left,'Opération');
    operationBox = uidropdown(left,'Items',{'Directe','Inverse'}, ...
        'Value','Directe','ValueChangedFcn',@updateHints);
    interpretationGrid=uigridlayout(left,[1 2],'ColumnWidth',{'fit','1x'}, ...
        'Padding',[0 0 0 0],'Visible','off');
    interpretationLabel=uilabel(interpretationGrid,'Text','Suite','FontWeight','bold');
    interpretationBox=uidropdown(interpretationGrid,'Tag','zInterpretation', ...
        'Items',{'Réponse impulsionnelle','Réponse à l’échelon','Suite quelconque','Analyser pôles et zéros'}, ...
        'ItemsData',{'impulsion','echelon','suite','polesZeros'},'Value','impulsion', ...
        'ValueChangedFcn',@updateStepHint);
    expressionLabel=fieldLabel(left,'Expression mathématique');
    equationBox = uieditfield(left,'text','Tag','equationSignal','FontName',palette.mono,'FontSize',14, ...
        'BackgroundColor',palette.soft,'FontColor',palette.ink);
    optionGrid=uigridlayout(left,[1 1],'Padding',[0 0 0 0],'RowSpacing',0, ...
        'BackgroundColor',palette.paper,'Tag','champsSaisie');
    optionGrid.Layout.Row=9;
    fields=struct([]); controls={}; optionLabels={}; advancedButton=[]; importButton=[];
    advancedOpen=false; historiqueExemple=''; affineControls={};
    lastDrawn='';
    taskKey={};
    suggestion='';
    sketch=uibutton(left,'Tag','dessinerFenetre','Text','Dessiner une fenêtre','ButtonPushedFcn',@drawWindow);
    drawBox=uicheckbox(left,'Text','Afficher les graphiques','Tag','tracerGraphiques', ...
        'Value',true);
    formGrid=uigridlayout(left,[2 2],'Visible','off');
    formGrid.Padding=[0 0 0 0];
    formNames={'Directe I','Directe II','Cascade','Parallèle'};
    formBoxes=gobjects(1,numel(formNames));
    for formIndex=1:numel(formNames)
        formBoxes(formIndex)=uicheckbox(formGrid,'Text',formNames{formIndex},'Value',formIndex>1);
    end
    schemaOptions=[];
    schemaChecks=gobjects(1,0);
    schemaNames={'Fonction de transfert','Schéma réduit','Retour unitaire', ...
        'Équation différentielle','Conditions de stabilité'};
    schemaKeys={'transfert','reduction','unitaire','equation','stabilite'};
    savedSchemas=struct('laplace',[],'z',[]);
    schemaWindow=[];
    solveButton=uibutton(left,'push','Text','Résoudre','Tag','resoudre', ...
        'FontName',palette.font,'FontSize',15,'FontWeight','bold', ...
        'BackgroundColor',palette.accent,'FontColor',[1 1 1],'ButtonPushedFcn',@solve);
    toggle.FontName=palette.font;
    toggle.BackgroundColor=palette.headerButton;
    toggle.FontColor=[1 1 1];
    foot=uilabel(left,'Text','', ...
        'FontSize',11,'FontColor',[0.38 0.44 0.53]);
    foot.WordWrap='on';
    helpButton=uibutton(left,'Text','▾  Aide-mémoire de saisie','Tag','toggleAide', ...
        'HorizontalAlignment','left','ButtonPushedFcn',@toggleHelp);
    syntaxHelp=uitextarea(left,'Tag','aideSaisie','Editable','off','FontName',palette.mono, ...
        'FontSize',12,'BackgroundColor',palette.soft,'FontColor',palette.ink);
    % Positions explicites : ne pas dépendre du placement automatique.
    equationBox.Layout.Row=7; sketch.Layout.Row=8; drawBox.Layout.Row=10;
    formGrid.Layout.Row=11; solveButton.Layout.Row=12; foot.Layout.Row=13;
    helpButton.Layout.Row=14; syntaxHelp.Layout.Row=15;
    for control=[modeBox operationBox interpretationBox]
        control.FontName=palette.font;
        control.FontSize=13;
        control.FontColor=palette.ink;
        control.BackgroundColor=palette.soft;
    end
    helpButton.BackgroundColor=palette.soft;
    sketch.BackgroundColor=palette.soft;
    sketch.FontColor=palette.ink;
    drawBox.FontName=palette.font;
    foot.FontName=palette.font;
    interpretationGrid.BackgroundColor=palette.paper;
    formGrid.BackgroundColor=palette.paper;

    results=uigridlayout(resultPanel,[1 1],'BackgroundColor',palette.paper);
    results.Padding=[8 8 8 8];
    tabs=uitabgroup(results);
    answerTab=uitab(tabs,'Title','Réponse','BackgroundColor',palette.paper);
    answerGrid=uigridlayout(answerTab,[3 2],'BackgroundColor',palette.paper);
    answerGrid.RowHeight={34,0,'fit'}; answerGrid.ColumnWidth={'1x',90};
    answerGrid.Scrollable='on'; answerGrid.Padding=[22 18 22 18];
    resultStatus=uilabel(answerGrid,'Text','Résultat','FontName',palette.font, ...
        'FontSize',16,'FontWeight','bold','FontColor',palette.ink);
    resultStatus.Layout.Row=1; resultStatus.Layout.Column=1;
    copyButton=uibutton(answerGrid,'Text','Copier','Tag','copierResultat','Enable','off', ...
        'BackgroundColor',palette.soft,'FontColor',palette.ink, ...
        'Tooltip','Copier une expression réutilisable','ButtonPushedFcn',@copyAnswer);
    copyButton.Layout.Row=1; copyButton.Layout.Column=2;
    copyBranch=uidropdown(answerGrid,'Items',{'Équation'},'Visible','off', ...
        'Tooltip','Choisir la RdC de l’équation à copier');
    copyBranch.Layout.Row=2; copyBranch.Layout.Column=[1 2];
    zReplies={};
    copyText='';
    solvedInput='';
    answer=uilabel(answerGrid,'Tag','resultatMathematique','Text','Saisir un signal puis résoudre.','WordWrap','on','FontSize',24, ...
        'HorizontalAlignment','left','VerticalAlignment','top');
    answer.Layout.Row=3; answer.Layout.Column=[1 2];
    answer.FontColor=palette.ink; answer.FontName=palette.font;
    textTab=uitab(tabs,'Title','Démarche','BackgroundColor',palette.paper);
    graphTab=uitab(tabs,'Title','Signal temporel','BackgroundColor',palette.paper);
    rocTab=[];
    blocksTab=[];
    textGrid=uigridlayout(textTab,[1 1],'BackgroundColor',palette.paper);
    textGrid.RowHeight={'fit'};
    textGrid.ColumnWidth={'1x'};
    textGrid.Scrollable='on';
    textGrid.Padding=[22 16 22 18];
    textGrid.RowSpacing=5;
    stepLabels=gobjects(1,0);
    stepKinds={};
    graphGrid=uigridlayout(graphTab,[2 1],'BackgroundColor',palette.paper);
    graphGrid.RowHeight={0,'1x'};
    zControls=uigridlayout(graphGrid,[1 2],'BackgroundColor',palette.paper);
    zControls.Padding=[0 0 0 0];
    branchBox=uidropdown(zControls,'Items',{'RdC'},'ValueChangedFcn',@refreshZ);
    componentBox=uidropdown(zControls,'Items',{'Partie réelle','Partie imaginaire','Module','Phase (rad)'},'ValueChangedFcn',@refreshZ);
    zPlot=[];
    laplacePlot=[];
    schemaRoc=[];
    schemaRocCache={};
    graphAx=uiaxes(graphGrid);
    rocGrid=[];
    laplaceRocBox=[];
    rocAx=[];
    styleAxes(graphAx);
    title(graphAx,'Graphique facultatif');

    spectraTab=[];
    spectrumGrid=[];
    axesSpec=gobjects(1,0);
    tabs.SelectionChangedFcn=@tabChanged;
    updateHints([],[]);
    writeRows({{'title','Première résolution'}, ...
        {'text','Choisissez une notion et une opération, puis saisissez une expression.'}, ...
        {'text','Complétez les champs proposés. Le bouton Répartir la saisie accepte aussi les anciennes expressions à points-virgules.'}});
    answer.Text={'Prêt à résoudre'; 'Modifiez l’exemple dans le panneau de gauche, puis cliquez sur Résoudre.'};
    answer.FontSize=19;
    copyButton.Enable='off';
    figureUI.SizeChangedFcn=@resizeWorkspace;
    resizeWorkspace([],[]);

    % --------------------------------------------------------------
    % INTERFACE : AJOUT ET SUPPRESSION D'INFORMATIONS FACULTATIVES
    % --------------------------------------------------------------
    function updateHints(~,~)
        isFourier=strcmp(modeBox.Value,'Fourier');
        if isempty(taskKey) || ~strcmp(modeBox.Value,taskKey{1})
            if isFourier
                operationBox.Items={'Directe','Inverse','Énergie', ...
                    'Échantillonnage','Comparer les spectres','Réponse fréquentielle'};
            elseif strcmp(modeBox.Value,'Z')
                operationBox.Items={'Directe','Inverse','Valeurs initiale et finale','Fonction de transfert','Réalisation de filtre','Équation aux différences','Réponse fréquentielle','Schéma fonctionnel'};
            else
                operationBox.Items={'Directe','Inverse','Valeurs initiale et finale','Fonction de transfert','Réponse à une entrée','Réponse à l’échelon','Équation différentielle','Réponse fréquentielle','Schéma fonctionnel'};
            end
        end
        currentTask={modeBox.Value,operationBox.Value};
        if isequal(currentTask,taskKey), return; end
        schemaTask=strcmp(operationBox.Value,'Schéma fonctionnel');
        leavingSchema=~isempty(taskKey) && strcmp(taskKey{2},'Schéma fonctionnel');
        frequencyTask=strcmp(operationBox.Value,'Réponse fréquentielle');
        taskKey=currentTask;
        context.Text=strjoin(currentTask,' · ');
        resultStatus.Text='Résultat'; resultStatus.FontColor=palette.ink;
        if ~isempty(blocksTab), delete(blocksTab); blocksTab=[]; end
        if (isFourier || frequencyTask) && isempty(spectraTab)
            spectraTab=uitab(tabs,'Title','Spectre de Fourier','BackgroundColor',palette.paper);
            spectrumGrid=uigridlayout(spectraTab,[2 2],'BackgroundColor',palette.paper);
        elseif ~isFourier && ~frequencyTask && ~isempty(spectraTab)
            if isequal(tabs.SelectedTab,spectraTab), tabs.SelectedTab=answerTab; end
            delete(spectraTab);
            spectraTab=[];
            spectrumGrid=[];
            axesSpec=gobjects(1,0);
        end
        if frequencyTask
            spectraTab.Title='Réponse fréquentielle';
        elseif isFourier
            spectraTab.Title='Spectre de Fourier';
        end
        if ~isFourier && isempty(rocTab)
            rocTab=uitab(tabs,'BackgroundColor',palette.paper);
            rocGrid=uigridlayout(rocTab,[2 1],'BackgroundColor',palette.paper);
            laplaceRocBox=uidropdown(rocGrid,'Tag','laplaceRocBranch','Items',{'RdC'}, ...
                'Visible','off','ValueChangedFcn',@refreshZ);
            rocAx=uiaxes(rocGrid); styleAxes(rocAx);
            title(rocAx,'Poles / region de convergence');
        elseif isFourier && ~isempty(rocTab)
            if isequal(tabs.SelectedTab,rocTab), tabs.SelectedTab=answerTab; end
            delete(rocTab);
            rocTab=[];
            rocGrid=[];
            laplaceRocBox=[];
            rocAx=[];
        end
        filterTask=strcmp(modeBox.Value,'Z') && strcmp(operationBox.Value,'Réalisation de filtre');
        zTransform=strcmp(modeBox.Value,'Z') && strcmp(operationBox.Value,'Inverse');
        laplaceInverse=strcmp(modeBox.Value,'Laplace') && strcmp(operationBox.Value,'Inverse');
        transferTask=strcmp(operationBox.Value,'Fonction de transfert');
        valuesTask=strcmp(operationBox.Value,'Valeurs initiale et finale');
        differenceTask=strcmp(modeBox.Value,'Z') && strcmp(operationBox.Value,'Équation aux différences');
        zFrequency=~isFourier && frequencyTask && strcmp(modeBox.Value,'Z');
        energyTask=strcmp(modeBox.Value,'Fourier') && strcmp(operationBox.Value,'Énergie');
        hasCalculation=zTransform || laplaceInverse || transferTask || zFrequency || energyTask || differenceTask;
        interpretationGrid.Visible=hasCalculation;
        left.RowHeight{5}=0;
        if hasCalculation, left.RowHeight{5}=36; end
        if transferTask
            interpretationLabel.Text='Calcul';
            interpretationBox.ItemsData={};
            interpretationBox.Items={'Fonction de transfert','Entrée','Sortie','Système inverse'};
            interpretationBox.ItemsData={'transfert','entree','sortie','inverse'};
            interpretationBox.Value='transfert';
        elseif laplaceInverse
            interpretationLabel.Text='Calcul';
            interpretationBox.ItemsData={};
            interpretationBox.Items={'Transformée inverse','Analyser pôles et zéros'};
            interpretationBox.ItemsData={'laplaceInverse','polesZeros'};
            interpretationBox.Value='laplaceInverse';
        elseif energyTask
            interpretationLabel.Text='Calcul';
            interpretationBox.ItemsData={};
            interpretationBox.Items={'Densité spectrale','Parseval','Énergie en bande'};
            interpretationBox.ItemsData={'densite','parseval','bande'};
            interpretationBox.Value='densite';
        elseif zFrequency
            interpretationLabel.Text='Calcul';
            interpretationBox.ItemsData={};
            interpretationBox.Items={'Analyser H(z)','Filtre coupe-bande','Corriger un filtre existant'};
            interpretationBox.ItemsData={'analyse','coupeBande','correction'};
            interpretationBox.Value='analyse';
        elseif differenceTask
            interpretationLabel.Text='Calcul';
            interpretationBox.ItemsData={};
            interpretationBox.Items={'Résoudre avec une excitation','Équation ↔ H(z)', ...
                'Trouver les conditions initiales','Trouver l’entrée x[n]'};
            interpretationBox.ItemsData={'excitation','conversion','conditions','entree'};
            interpretationBox.Value='excitation';
        elseif zTransform && ~ismember('impulsion',interpretationBox.ItemsData)
            interpretationLabel.Text='Suite';
            interpretationBox.ItemsData={};
            interpretationBox.Items={'Réponse impulsionnelle','Réponse à l’échelon','Suite quelconque','Analyser pôles et zéros'};
            interpretationBox.ItemsData={'impulsion','echelon','suite','polesZeros'};
            interpretationBox.Value='impulsion';
        end
        formGrid.Visible=filterTask; drawBox.Visible=~(filterTask || transferTask || valuesTask);
        left.RowHeight{11}=0; left.RowHeight{10}=37;
        if filterTask, left.RowHeight{11}=58; left.RowHeight{10}=0; end
        if transferTask || valuesTask, left.RowHeight{10}=0; end
        zPlot=[]; laplacePlot=[]; schemaRoc=[]; schemaRocCache={};
        if ~isempty(rocTab)
            rocGrid.RowHeight={0,'1x'}; laplaceRocBox.Visible='off';
            laplaceRocBox.Tooltip='';
        end
        zReplies={}; copyBranch.Visible='off'; answerGrid.RowHeight{2}=0;
        copyButton.Enable='off';
        if strcmp(modeBox.Value,'Z')
            graphTab.Title='Signal discret'; rocTab.Title='Pôles-zéros et ROC';
            graphGrid.RowHeight={32,'1x'};
        elseif strcmp(modeBox.Value,'Laplace')
            graphTab.Title='Signal temporel'; rocTab.Title='Pôles-zéros et RdC';
            graphGrid.RowHeight={32,'1x'};
        else
            graphTab.Title='Signal temporel';
            graphGrid.RowHeight={0,'1x'};
        end
        if strcmp(modeBox.Value,'Fourier')
            if strcmp(operationBox.Value,'Directe')
                suggestion='25*exp(-5*t)*u(t)';
            else
                suggestion='1/(5+1i*omega)';
            end
        elseif strcmp(modeBox.Value,'Laplace')
            if strcmp(operationBox.Value,'Directe')
                suggestion='25*exp(-5*t)*u(t)';
            else
                switch operationBox.Value
                    case 'Inverse', suggestion='3*s/(s^2-s-2); support=causal';
                    case 'Valeurs initiale et finale', suggestion='Y(s)=(s^2+4*s+1)/(s*(s+1)*(s+2)); support=causal';
                    case 'Fonction de transfert', suggestion=exempleTransfert();
                    case 'Réponse à une entrée'
                        suggestion='H(s)=(s+2)/(s^2+2*s-3); x(t)=delta(t)+exp(-2*t)*u(t); stable';
                    case 'Réponse à l’échelon'
                        suggestion='H(s)=1/((s+1)*(s+2)); rocMin=-1';
                    case 'Équation différentielle'
                        suggestion="y''(t)+3*y'(t)+2*y(t)=1; y(0)=1; y'(0)=1";
                    case 'Réponse fréquentielle'
                        suggestion='H(s)=s^2/(s+10)^2; support=causal; points=1,10,100';
                end
            end
        else
            if strcmp(operationBox.Value,'Directe')
                suggestion='(0.5)^n*u[n]';
            elseif transferTask
                suggestion=exempleTransfert();
            elseif valuesTask
                suggestion='Y(z)=1/(1-z^(-1)); support=causal';
            elseif filterTask
                suggestion='H(z)=1/(1-0.49*z^-2)';
            elseif strcmp(operationBox.Value,'Équation aux différences')
                suggestion='y[n]+6*y[n-1]+8*y[n-2]=8*delta[n]; y[-1]=5; y[-2]=2';
            elseif frequencyTask
                suggestion='H(z)=3*(1+z^-2); support=causal; Fe=120';
            else
                suggestion='(2-z^(-1))/(1-z^(-1)-0.75*z^(-2)); support=causal';
            end
        end
        active=strcmp(modeBox.Value,'Fourier') && strcmp(operationBox.Value,'Directe');
        sketch.Visible=active;
        left.RowHeight{8}=0;
        if active, left.RowHeight{8}=32; end
        if active
            suggestion='-rect(t+3.5,3)+trian(t-1,4)';
        end
        if energyTask
            suggestion='A*exp(-a*t)*(u(t)-u(t-1))';
        end
        if isFourier && frequencyTask
            suggestion="y'(t)+y(t)=x(t)";
        end
        newTask=ismember(operationBox.Value,{'Échantillonnage','Comparer les spectres'});
        if newTask
            switch operationBox.Value
                case 'Échantillonnage', suggestion='4*cos(20*t)+2*sin(40*t); omegae=100';
                case 'Comparer les spectres', suggestion='X(w)=sin(w); Y(w)=cos(w); Z(w)=exp(-w^2)';
            end
        end
        if schemaTask, suggestion=''; end
        equationBox.Value=suggestion;
        if strcmp(modeBox.Value,'Fourier') && strcmp(operationBox.Value,'Directe')
            foot.Text='Période et indices : champs dédiés.';
        elseif strcmp(modeBox.Value,'Fourier') && strcmp(operationBox.Value,'Échantillonnage')
            foot.Text='Pulsation d’échantillonnage : champ dédié.';
        elseif zTransform
            updateStepHint([],[]);
        else
            foot.Text='';
        end
        resizeHint();
        syntaxHelp.Value=syntaxReminder(modeBox.Value,operationBox.Value,interpretationBox.Value);
        lastDrawn='';
        if schemaTask || leavingSchema, configurerSchema(); end
        configurerSaisie();
        if ~schemaTask, exempleSaisie(); end
    end

    function updateStepHint(~,~)
        if strcmp(operationBox.Value,'Fonction de transfert')
            equationBox.Value=exempleTransfert();
            configurerSaisie(); exempleSaisie();
            syntaxHelp.Value=syntaxReminder(modeBox.Value,operationBox.Value,interpretationBox.Value);
            return
        end
        if ~strcmp(modeBox.Value,'Z')
            if strcmp(operationBox.Value,'Énergie') && strcmp(interpretationBox.Value,'bande')
                equationBox.Value='20*exp(-2*t)*u(t); bandes=0,2*sqrt(3); miroir=oui; facteur=40';
            elseif strcmp(operationBox.Value,'Énergie'), equationBox.Value=suggestion; end
            if strcmp(operationBox.Value,'Inverse')
                if strcmp(interpretationBox.Value,'laplaceInverse')
                    equationBox.Value=suggestion;
                    if ~isempty(spectraTab)
                        if isequal(tabs.SelectedTab,spectraTab), tabs.SelectedTab=answerTab; end
                        delete(spectraTab); spectraTab=[]; spectrumGrid=[]; axesSpec=gobjects(1,0);
                    end
                end
            end
            configurerSaisie(); exempleSaisie();
            syntaxHelp.Value=syntaxReminder(modeBox.Value,operationBox.Value,interpretationBox.Value); return
        end
        foot.Text='';
        if strcmp(operationBox.Value,'Inverse') && ~strcmp(interpretationBox.Value,'polesZeros') && ~isempty(spectraTab)
            if isequal(tabs.SelectedTab,spectraTab), tabs.SelectedTab=answerTab; end
            delete(spectraTab); spectraTab=[]; spectrumGrid=[]; axesSpec=gobjects(1,0);
        end
        if strcmp(operationBox.Value,'Réponse fréquentielle')
            if strcmp(interpretationBox.Value,'coupeBande')
                equationBox.Value='Fe=480; f0=60; G=1';
                foot.Text='Fe : échantillonnage · f0 : fréquence à supprimer (Hz)';
            elseif strcmp(interpretationBox.Value,'correction')
                equationBox.Value='1-sqrt(2)*z^-1+z^-2; Fe=480; objectif=bas; egalisation=nyquist';
            else
                equationBox.Value=suggestion;
            end
        elseif strcmp(operationBox.Value,'Équation aux différences')
            switch interpretationBox.Value
                case 'conversion'
                    equationBox.Value='y[n]=x[n]+y[n-2]/4';
                    foot.Text='Saisir une récurrence ou H(z). Champ Entrée imposée : x[n] pour calculer y[n].';
                case 'conditions'
                    equationBox.Value='y[n]=x[n]+y[n-2]/4; y[n]=(1/2)^n*u[n]; x[n]=0';
                    foot.Text='Indiquer la sortie imposée et l’entrée connue.';
                case 'entree'
                    equationBox.Value='y[n]=x[n]+y[n-2]/4; y[n]=(1/2)^n*u[n]; repos';
                    foot.Text='Indiquer la sortie imposée et les conditions initiales.';
                otherwise
                    equationBox.Value=suggestion;
            end
        elseif strcmp(interpretationBox.Value,'echelon') && strcmp(operationBox.Value,'Inverse')
            foot.Text='Donne H(z) ou une fraction seule. Si tu as déjà S(z), écris S(z)=…';
        end
        resizeHint();
        configurerSaisie(); exempleSaisie();
        syntaxHelp.Value=syntaxReminder(modeBox.Value,operationBox.Value,interpretationBox.Value);
    end

    function configurerSaisie()
        delete(optionGrid.Children);
        fields=champsSaisie(modeBox.Value,operationBox.Value,interpretationBox.Value);
        rootsTask=strcmp(operationBox.Value,'Inverse') && strcmp(interpretationBox.Value,'polesZeros');
        if ~strcmp(operationBox.Value,'Schéma fonctionnel')
            expressionLabel.Visible=~rootsTask; equationBox.Visible=~rootsTask;
            left.RowHeight{6}=20*~rootsTask; left.RowHeight{7}=43*~rootsTask;
            expressionLabel.Text='Expression mathématique';
            if strcmp(operationBox.Value,'Fonction de transfert')
                if strcmp(modeBox.Value,'Z'), base='z'; else, base='s'; end
                symbol='Y';
                if ismember(interpretationBox.Value,{'sortie','inverse'}), symbol='H'; end
                expressionLabel.Text=[symbol '(' base ')'];
            end
            if strcmp(operationBox.Value,'Réponse à une entrée'), expressionLabel.Text='Système H(s)'; end
            if strcmp(operationBox.Value,'Réponse fréquentielle'), expressionLabel.Text='Système / fonction de transfert'; end
            if ismember('objectif',{fields.key}), expressionLabel.Text='Fonction de transfert H(z)'; end
            if ismember('f0',{fields.key}), expressionLabel.Text='Saisie historique (facultative)'; end
        end
        controls=cell(1,numel(fields)); optionLabels=controls; affineControls={};
        advancedOpen=false; advancedButton=[]; importButton=[];
        if isempty(fields), left.RowHeight{9}=0; return; end
        row=1;
        if ~rootsTask
            imports=uigridlayout(optionGrid,[1 2],'ColumnWidth',{'3x','1x'}, ...
            'Padding',[0 0 0 0],'ColumnSpacing',3);
        imports.Layout.Row=row; row=row+1;
        importButton=uibutton(imports,'Text','Répartir la saisie','Tag','importSaisie', ...
            'Tooltip','Colle une ancienne saisie puis clique ici pour remplir les champs.', ...
            'ButtonPushedFcn',@importerSaisie);
        uibutton(imports,'Text','Exemple','Tag','exempleSaisie', ...
            'Tooltip','Remplacer les données actuelles par un exemple complet.', ...
            'ButtonPushedFcn',@chargerExemple);
        end
        for j=1:numel(fields)
            f=fields(j);
            if f.advanced, continue; end
            row=creerChamp(j,row);
        end
        if any([fields.advanced])
            advancedButton=uibutton(optionGrid,'Text','▸ Paramètres avancés','Tag','toggleParametres', ...
                'HorizontalAlignment','left','ButtonPushedFcn',@basculerAvances);
            advancedButton.Layout.Row=row; row=row+1;
            % Construire les options avancées seulement à leur ouverture.
        end
        optionGrid.RowHeight=repmat({24},1,row-1);
        adapterHauteur();
    end

    function row=creerChamp(j,row)
            f=fields(j);
            if strcmp(f.kind,'check')
                default=ismember(f.key,{'result_analyse','result_initiale','result_finale'});
                c=uicheckbox(optionGrid,'Text',f.label,'Value',default,'Tag',['saisie_' f.key]);
                c.Layout.Row=row; row=row+1;
            else
                lab=fieldLabel(optionGrid,f.label); lab.FontSize=11;
                lab.Layout.Row=row; row=row+1; optionLabels{j}=lab;
                switch f.kind
                    case 'objectif'
                        c=uidropdown(optionGrid,'Items',{'Atténuer les hautes fréquences','Atténuer les basses fréquences','Correcteur personnalisé'},'ItemsData',{'bas','haut','personnalise'},'Value','bas','ValueChangedFcn',@(~,~) adapterHauteur());
                    case 'egalisation'
                        c=uidropdown(optionGrid,'Items',{'0 Hz et Nyquist','Deux fréquences personnalisées'},'ItemsData',{'nyquist','personnalisee'},'Value','nyquist','ValueChangedFcn',@(~,~) adapterHauteur());
                    case 'support'
                        items={'Non spécifié','Causal','Anticausal','Bilatéral'};
                        data={'nonprecise','causal','anticausal','bilateral'};
                        if strcmp(operationBox.Value,'Directe'), items=items(1:3); data=data(1:3); end
                        c=uidropdown(optionGrid,'Items',items,'ItemsData',data,'Value','nonprecise');
                    case 'stability'
                        c=uidropdown(optionGrid,'Items',{'Non spécifiée','Stable','Instable'}, ...
                            'ItemsData',{'nonprecise','stable','instable'},'Value','nonprecise');
                    case 'mirror'
                        c=uidropdown(optionGrid,'Items',{'Par défaut','Oui','Non'}, ...
                            'ItemsData',{'nonprecise','oui','non'},'Value','nonprecise');
                    case 'multi'
                        c=uitextarea(optionGrid,'Value',{''},'Tooltip',f.hint);
                    case 'affine'
                        c=uigridlayout(optionGrid,[1 3],'Padding',[0 0 0 0],'ColumnSpacing',3);
                        for k=1:3
                            a={'a','b','c'};
                            h=uieditfield(c,'text','Placeholder',a{k},'Tag',['saisie_affine_' a{k}]);
                            h.Layout.Column=k; affineControls{k}=h;
                        end
                    otherwise
                        c=uieditfield(optionGrid,'text','Placeholder',f.hint);
                        if strcmp(f.key,'G'), c.Value='1'; end
                        if strcmp(f.key,'Fe') && strcmp(interpretationBox.Value,'correction')
                            c.Value='480'; % Valeur réelle de l’exemple 5.25.
                        end
                        if strcmp(f.key,'correcteur'), c.Value='1-z0*z^-1'; end
                end
                c.Layout.Row=row; row=row+1; c.Tag=['saisie_' f.key];
            end
            controls{j}=c;
    end

    function basculerAvances(~,~)
        advancedOpen=~advancedOpen;
        if advancedOpen, creerAvances(); end
        if advancedOpen, advancedButton.Text='▾ Paramètres avancés';
        else, advancedButton.Text='▸ Paramètres avancés'; end
        adapterHauteur();
    end

    function creerAvances()
        row=numel(optionGrid.RowHeight)+1;
        for j=1:numel(fields)
            if fields(j).advanced && isempty(controls{j}), row=creerChamp(j,row); end
        end
        optionGrid.RowHeight=repmat({24},1,row-1);
    end

    function adapterHauteur()
        heights=repmat({24},1,numel(optionGrid.RowHeight));
        for j=1:numel(fields)
            visible=~fields(j).advanced || advancedOpen;
            c=controls{j}; if isempty(c), continue; end
            if ismember('objectif',{fields.key})
                objectif=controls{strcmp({fields.key},'objectif')}.Value;
                condition=controls{strcmp({fields.key},'egalisation')}.Value;
                if strcmp(fields(j).key,'correcteur')
                    c.Editable=strcmp(objectif,'personnalise');
                    if ismember(objectif,{'bas','haut'}), c.Value='1-z0*z^-1'; end
                elseif ismember(fields(j).key,{'f1','f2'}), visible=strcmp(condition,'personnalisee'); end
            end
            c.Visible=visible;
            if ~isempty(optionLabels{j})
                l=optionLabels{j}; l.Visible=visible; heights{l.Layout.Row}=17*visible;
            end
            h=28; if strcmp(fields(j).kind,'multi'), h=55; end
            heights{c.Layout.Row}=h*visible;
        end
        optionGrid.RowHeight=heights;
        left.RowHeight{9}=sum([heights{:}]);
    end

    function values=valeursSaisie()
        values=repmat({''},1,numel(fields));
        for j=1:numel(fields)
            c=controls{j}; if isempty(c), continue; end
            if ismember(fields(j).key,{'f1','f2'}) && strcmp(c.Visible,'off'), continue; end
            switch fields(j).kind
                case 'check'
                    if c.Value, values{j}=fields(j).key; end
                case 'multi'
                    values{j}=strtrim(strjoin(cellstr(string(c.Value)),newline));
                case 'affine'
                    vals=cellfun(@(h)h.Value,affineControls,'UniformOutput',false);
                    if any(~cellfun(@isempty,vals)), values{j}=strjoin(vals,','); end
                otherwise
                    values{j}=strtrim(c.Value);
                    if strcmp(values{j},'nonprecise'), values{j}=''; end
            end
        end
    end

    function exempleSaisie()
        if isempty(fields) || ismember('poles',{fields.key}), return; end
        % Les exemples sont répartis uniquement sur demande : les options
        % facultatives restent vides et les anciens scripts peuvent coller
        % directement une expression complète.
        original=equationBox.Value; historiqueExemple=original;
        if ismember('f0',{fields.key}), equationBox.Value='';
        else
            parts=strsplit(original,';'); equationBox.Value=strtrim(parts{1});
        end
        equationBox.Tooltip='Saisir l’expression seule. Exemple remplit les champs.';
    end

    function example=exempleTransfert()
        if strcmp(modeBox.Value,'Z')
            H='H(z)=1/(1-z^(-1)/2)'; X='X(z)=1'; Y='Y(z)=1/(1-z^(-1)/2)';
        else
            H='H(s)=2-1/s-3/(s+2)'; X='X(s)=1'; Y='Y(s)=2-1/s-3/(s+2)';
        end
        switch interpretationBox.Value
            case 'entree', example=[Y '; ' H];
            case 'sortie', example=[H '; ' X];
            case 'inverse', example=H;
            otherwise, example=[Y '; ' X];
        end
    end

    function chargerExemple(~,~)
        values=repmat({''},1,numel(fields));
        if strcmp(operationBox.Value,'Valeurs initiale et finale')
            selected=startsWith({fields.key},'result_');
            values(selected)={fields(selected).key};
        end
        appliquerImport(historiqueExemple,values);
    end

    function importerSaisie(~,~)
        values=valeursSaisie();
        idx=find(strcmp({fields.key},'G'),1);
        if ~isempty(idx) && strcmp(values{idx},'1'), values{idx}=''; end
        appliquerImport(equationBox.Value,values);
    end

    function appliquerImport(source,existing)
        try
            [expr,values]=saisieStructuree('import',source,fields,existing);
            % Vérifier la composition avant de modifier les contrôles.
            saisieStructuree('compose',expr,fields,values);
            creerAvances();
            for j=1:numel(fields)
                c=controls{j}; value=values{j};
                switch fields(j).kind
                    case 'check', c.Value=~isempty(value);
                    case 'multi', c.Value=cellstr(splitlines(string(value)));
                    case 'affine'
                        vals={'','',''}; names={'a','b','c'};
                        if ~isempty(value), vals=strsplit(value,','); end
                        for k=1:3, affineControls{k}.Value=vals{k}; end
                    case 'support'
                        if isempty(value), value='nonprecise'; end
                        if ~ismember(value,c.ItemsData)
                            if ismember(value,{'n>=0','t>=0','causale'}), value='causal';
                            elseif ismember(value,{'n<0','t<=0','n<=-1','anticausale'}), value='anticausal';
                            elseif ismember(value,{'bilatéral','bilatérale','bilaterale'}), value='bilateral'; end
                        end
                        c.Value=value;
                    case {'stability','mirror'}
                        if isempty(value), value='nonprecise'; end
                        c.Value=value;
                    case 'objectif'
                        if isempty(value), value='bas'; end; c.Value=value;
                    case 'egalisation'
                        if isempty(value), value='nyquist'; end; c.Value=value;
                    otherwise
                        if strcmp(fields(j).key,'G') && isempty(value), value='1'; end
                        if strcmp(fields(j).key,'correcteur') && isempty(value), value='1-z0*z^-1'; end
                        c.Value=value;
                end
            end
            equationBox.Value=expr; advancedOpen=true;
            if ~isempty(advancedButton), advancedButton.Text='▾ Paramètres avancés'; end
            adapterHauteur();
        catch err
            uialert(figureUI,err.message,'Saisie à vérifier');
        end
    end

    function resizeHint
        foot.Visible=~isempty(foot.Text);
        if foot.Visible
            left.RowHeight{13}=26;
        else
            left.RowHeight{13}=0;
        end
    end

    function toggleInput(~,~)
        if strcmp(inputPanel.Visible,'on')
            inputPanel.Visible='off'; resultPanel.Layout.Column=[1 2];
            toggle.Text='Afficher la saisie';
            toggle.Tooltip='Rétablir le panneau de configuration';
        else
            resultPanel.Layout.Column=2;
            inputPanel.Visible='on'; toggle.Text='Replier la saisie';
            toggle.Tooltip='Agrandir l’espace des résultats';
        end
        resizeWorkspace([],[]);
    end

    function resizeWorkspace(~,~)
        available=figureUI.Position(3);
        if inputPanel.Visible
            main.ColumnWidth={min(340,max(248,round(available*0.27))),'1x'};
        else
            main.ColumnWidth={0,'1x'};
        end
        resizeHelp();
        if available<900
            main.Padding=[9 9 9 9];
            context.Visible='off';
            header.ColumnWidth={'1x',0,140};
            answerGrid.Padding=[13 14 13 14];
            textGrid.Padding=[13 14 13 14];
        else
            main.Padding=[14 14 14 14];
            context.Visible='on';
            header.ColumnWidth={'1x',210,140};
            answerGrid.Padding=[22 18 22 18];
            textGrid.Padding=[22 16 22 18];
        end
    end

    function toggleHelp(~,~)
        syntaxHelp.Visible=~syntaxHelp.Visible;
        if syntaxHelp.Visible
            helpButton.Text='▾  Aide-mémoire de saisie';
        else
            helpButton.Text='▸  Aide-mémoire de saisie';
        end
        resizeHelp();
    end

    function resizeHelp
        if ~syntaxHelp.Visible
            left.RowHeight{15}=0;
        else
            % La zone est défilable : réserver une hauteur lisible même
            % lorsque les champs structurés occupent tout le panneau.
            left.RowHeight{15}=112;
        end
    end

    function label=fieldLabel(parent,caption)
        label=uilabel(parent,'Text',caption,'FontName',palette.font, ...
            'FontSize',12,'FontWeight','bold','FontColor',palette.ink);
    end

    function drawWindow(~,~)
        if strcmp(operationBox.Value,'Schéma fonctionnel'), ouvrirSchema(); return; end
        editeurSignal(figureUI,equationBox.Value,@setSignal,@solve);
    end

    function configurerSchema()
        active=strcmp(operationBox.Value,'Schéma fonctionnel');
        expressionLabel.Text='Expression mathématique';
        equationBox.Placeholder='';
        equationBox.Tooltip='';
        expressionLabel.Visible='on'; equationBox.Visible='on';
        left.RowHeight{6}=20; left.RowHeight{7}=43;
        sketch.Text='Dessiner une fenêtre'; solveButton.Text='Résoudre';
        drawBox.Text='Afficher les graphiques';
        if ~isempty(schemaOptions), schemaOptions.Visible='off'; end
        if ~active, return; end
        if isempty(schemaOptions)
            schemaOptions=uigridlayout(left,[5 1],'Padding',[0 0 0 0], ...
                'RowSpacing',1,'BackgroundColor',palette.paper,'Tag','choixSchema');
            schemaOptions.Layout.Row=11;
            for j=1:numel(schemaNames)
                schemaChecks(j)=uicheckbox(schemaOptions,'Text',schemaNames{j},'Value',j==1, ...
                    'Tag',['schema_' schemaKeys{j}],'ValueChangedFcn',@(~,~) configurerSchema());
            end
        end
        domain=lower(modeBox.Value);
        disc=strcmp(domain,'z');
        schemaChecks(4).Visible=~disc; schemaChecks(5).Visible=~disc;
        schemaOptions.RowHeight={21,21,21,21,21};
        if disc, schemaOptions.RowHeight(4:5)={0,0}; end
        sketch.Text='Dessiner le schéma';
        drawBox.Text='Afficher les schémas équivalents';
        sketch.Visible='on'; left.RowHeight{8}=32;
        ready=~isempty(savedSchemas.(domain));
        schemaOptions.Visible=ready;
        left.RowHeight{11}=0;
        if ready
            sketch.Text='Modifier le schéma';
            left.RowHeight{11}=110-42*disc;
            foot.Text='Schéma reçu. Coche les résultats souhaités.';
        else
            solveButton.Text='Ouvrir l’éditeur';
            foot.Text='Dessine le schéma, puis utilise-le dans MATLAB.';
        end
        gain=ready && ~disc && schemaChecks(5).Value;
        expressionLabel.Text='Symbole du gain à étudier';
        expressionLabel.Visible=gain; equationBox.Visible=gain;
        if gain
            equationBox.Placeholder='Automatique si un seul symbole';
            equationBox.Tooltip='Écris son nom, par exemple k. L’application cherche pour quelles valeurs réelles de k chaque cas est possible.';
            foot.Text='Ex. k, sans valeur ni signe =. Vide si le schéma n’a qu’un symbole.';
        end
        left.RowHeight{6}=20*gain; left.RowHeight{7}=43*gain;
        syntaxHelp.Value=syntaxReminder(modeBox.Value,operationBox.Value,interpretationBox.Value);
        resizeHint();
    end

    function ouvrirSchema()
        if ~isempty(schemaWindow) && isvalid(schemaWindow), figure(schemaWindow); return; end
        root=fileparts(fileparts(mfilename('fullpath')));
        addpath(fullfile(root,'prototype_schemas'));
        domain=lower(modeBox.Value);
        previous=savedSchemas.(domain);
        raw='';
        if ~isempty(previous), raw=previous.json; end
        schemaWindow=PrototypeSchemas(domain,@recevoirSchema,raw);
        figureUI.DeleteFcn=@(~,~) fermerSchema();
    end

    function fermerSchema()
        if ~isempty(schemaWindow) && isvalid(schemaWindow), delete(schemaWindow); end
    end

    function recevoirSchema(schema,raw)
        if ~isvalid(figureUI), return; end
        savedSchemas.(schema.domain)=struct('data',schema,'json',raw,'key',[],'result',[]);
        if strcmp(operationBox.Value,'Schéma fonctionnel') && strcmpi(modeBox.Value,schema.domain)
            configurerSchema();
            resultStatus.Text='Schéma reçu';
            answer.Interpreter='none'; answer.Text='Coche les résultats souhaités, puis clique sur Résoudre.';
            copyText=''; copyButton.Enable='off';
            if ~isempty(schemaRoc)
                schemaRoc=[]; schemaRocCache={};
                rocGrid.RowHeight={0,'1x'}; laplaceRocBox.Visible='off';
                cla(rocAx);
            end
            if ~isempty(blocksTab), delete(blocksTab); blocksTab=[]; end
            tabs.SelectedTab=answerTab;
        end
    end

    function setSignal(expression)
        equationBox.Value=expression; lastDrawn=expression;
    end

    % --------------------------------------------------------------
    % DEMARCHE : AFFICHAGE LATEX (PAS DE TERMINAL)
    % --------------------------------------------------------------
    function writeRows(rows)
        answerGrid.RowHeight{3}='fit'; answer.FontSize=24;
        copyButton.Enable='on';
        if isempty(rows), rows={{'text','Aucun resultat.'}}; end
        number=0;
        for k=1:numel(rows)
            if strcmp(rows{k}{1},'title') && numel(rows)>1 && ~strcmp(rows{k}{2},'Resolution impossible avec les donnees actuelles')
                number=number+1;
                stepTitle=regexprep(rows{k}{2},'^(?:Etape \d+\s*-\s*|\d+\.\s*)','');
                rows{k}{2}=sprintf('Étape %d · %s',number,stepTitle);
            end
            if strcmp(rows{k}{1},'eq')
                rows{k}{2}=notationCours(rows{k}{2});
            end
        end
        answer.Interpreter='none'; answer.Text=rows{end}{2};
        for rr=numel(rows):-1:1
            if strcmp(rows{rr}{1},'eq') && (~isempty(regexp(rows{rr}{2},'^(X|Y|S_x)','once')) || ...
                    startsWith(rows{rr}{2},{'P_D(\omega)=','x[n]=','x(t)='}))
                answer.Interpreter='latex'; answer.Text=['$' rows{rr}{2} '$']; break
            elseif startsWith(rows{rr}{2},'X(ω) =')
                answer.Text=rows{rr}{2}; break
            end
        end
        count=numel(rows);
        if count<numel(stepLabels)
            delete(stepLabels(count+1:end));
            stepLabels(count+1:end)=[];
            stepKinds(count+1:end)=[];
        end
        heights=cell(1,count);
        for ii=1:numel(rows)
            kind=rows{ii}{1}; txt=char(rows{ii}{2});
            switch kind
                case 'title'
                    heights{ii}=37;
                    style={'FontSize',16,'FontName',palette.font,'FontWeight','bold','FontColor',palette.accent,'WordWrap','on'};
                case 'eq'
                    [heights{ii},fontSize]=equationSize(txt);
                    txt=['$' txt '$'];
                    style={'Interpreter','latex','FontSize',fontSize,'FontColor',palette.ink,'BackgroundColor',palette.soft};
                otherwise
                    heights{ii}='fit';
                    style={'FontSize',13,'FontName',palette.font,'WordWrap','on','FontColor',palette.muted};
            end
            if ii<=numel(stepLabels) && strcmp(stepKinds{ii},kind)
                label=stepLabels(ii);
                if ~strcmp(label.Text,txt), label.Text=txt; end
                if strcmp(kind,'eq'), label.FontSize=fontSize; end
            else
                if ii<=numel(stepLabels), delete(stepLabels(ii)); end
                label=uilabel(textGrid,'Text',txt,style{:});
                label.Layout.Row=ii;
                label.Layout.Column=1;
                stepLabels(ii)=label;
                stepKinds{ii}=kind;
            end
        end
        textGrid.RowHeight=heights;
    end
    function R=add(R,kind,txt)
        R{end+1}={kind,txt};
    end
    function solve(~,~)
        if strcmp(operationBox.Value,'Schéma fonctionnel') && isempty(savedSchemas.(lower(modeBox.Value)))
            ouvrirSchema();
            return
        end
        resultStatus.Text='Calcul en cours…'; resultStatus.FontColor=palette.muted;
        solveButton.Enable='off';
        try
            executerResolution();
        catch err
            finishSolve(solveButton,resultStatus,palette.ink);
            rethrow(err);
        end
        finishSolve(solveButton,resultStatus,palette.ink);
    end

    function executerResolution()
        zPlot=[]; laplacePlot=[]; schemaRoc=[]; schemaRocCache={};
        if ~isempty(rocTab)
            rocGrid.RowHeight={0,'1x'}; laplaceRocBox.Visible='off';
            cla(rocAx);
        end
        zReplies={}; copyBranch.Visible='off'; answerGrid.RowHeight{2}=0;
        solvedInput='';
        copyText=''; copyButton.Enable='off'; copyButton.Text='Copier';
        for ax=axesSpec
            if ~isempty(ax.Children), cla(ax); end
        end
        if ~isempty(graphAx.Children), cla(graphAx); end
        xlim(graphAx,'auto');
        try
            if strcmp(operationBox.Value,'Inverse') && strcmp(interpretationBox.Value,'polesZeros')
                values=valeursSaisie(); keys={fields.key}; selected={}; args={};
                for i=1:numel(keys)
                    if isempty(values{i}), continue; end
                    if startsWith(keys{i},'result_'), selected{end+1}=keys{i}(8:end);
                    else
                        if strcmp(keys{i},'condition') && strcmp(modeBox.Value,'Laplace')
                            conditions=strtrim(regexp(values{i},'[\r\n;]+','split'));
                            args=[args strcat('condition=',conditions(~cellfun(@isempty,conditions)))];
                        else
                            assert(~contains(values{i},';'),'Une seule valeur ou liste par champ.');
                            args{end+1}=[keys{i} '=' values{i}];
                        end
                    end
                end
                assert(~isempty(selected),'Cocher au moins un résultat.');
                args{end+1}=['resultats=' strjoin(selected,',')];
                isZ=strcmp(modeBox.Value,'Z');
                if isZ
                    S=analysePolesZerosZ(strjoin(args,';'),drawBox.Value);
                    copyLabels={'Copier H(z)'}; timeCopy='Copier h[n] · ';
                else
                    S=analysePolesZerosLaplace(strjoin(args,';'),drawBox.Value);
                    copyLabels={'Copier H(s)'}; timeCopy='Copier h(t) · ';
                end
                if drawBox.Value && ~isempty(S.branches) && (ismember('carte',selected) || ismember('impulsion',selected))
                    if isZ
                        zPlot=S; labels=branchLabels(S.branches);
                    else
                        laplacePlot=S; labels={S.branches.selectorLabel};
                        if S.mapRequested && numel(labels)>1
                            laplaceRocBox.Items=labels; laplaceRocBox.Value=labels{1};
                            rocGrid.RowHeight={32,'1x'}; laplaceRocBox.Visible='on';
                        end
                    end
                    branchBox.Items=labels; branchBox.Value=labels{1};
                    try
                        refreshZ([],[]);
                    catch err
                        S.rows{end+1}={'text',['Graphiques · ' err.message]};
                    end
                end
                if ~isempty(S.plots) && isempty(spectraTab)
                    spectraTab=uitab(tabs,'Title','Réponse fréquentielle','BackgroundColor',palette.paper);
                    spectrumGrid=uigridlayout(spectraTab,[2 2],'BackgroundColor',palette.paper);
                end
                tracerReponseFrequentielle(S.plots);
                writeRows(S.rows); showAnswer(S.answers); copyText=S.copy;
                copies={S.copy};
                if isfield(S,'frequency') && ~isempty(S.frequency.copy)
                    copies{end+1}=S.frequency.copy; copyLabels{end+1}='Copier la réponse fréquentielle';
                end
                if isfield(S,'recurrenceCopy')
                    copies{end+1}=S.recurrenceCopy; copyLabels{end+1}='Copier l’équation aux différences';
                end
                if isfield(S,'copies') && ~isempty(S.copies)
                    copies=[copies S.copies];
                    if isZ, labels=branchLabels(S.branches); else, labels={S.branches.selectorLabel}; end
                    copyLabels=[copyLabels cellfun(@(label) [timeCopy label],labels,'UniformOutput',false)];
                end
                if numel(copies)>1
                    zReplies=copies; copyBranch.Items=copyLabels;
                    copyBranch.ItemsData=1:numel(zReplies); copyBranch.Value=1;
                    copyBranch.Visible='on'; answerGrid.RowHeight{2}=32;
                end
                copyButton.Text='Copier'; copyButton.Enable='on'; tabs.SelectedTab=answerTab; return
            end
            if strcmp(operationBox.Value,'Valeurs initiale et finale')
                values=valeursSaisie(); keys={fields.key};
                selected=startsWith(keys,'result_');
                initiale=~isempty(values{strcmp(keys,'result_initiale')});
                finale=~isempty(values{strcmp(keys,'result_finale')});
                solvedInput=saisieStructuree('compose',equationBox.Value,fields(~selected),values(~selected));
                S=valeursInitialeFinale(solvedInput,modeBox.Value,initiale,finale);
                writeRows(S.rows); showAnswer(S.answers); copyText=S.copy;
                copyButton.Enable=~isempty(copyText); tabs.SelectedTab=answerTab; return
            end
            solvedInput=saisieStructuree('compose',equationBox.Value,fields,valeursSaisie());
            if strcmp(operationBox.Value,'Fonction de transfert')
                S=fonctionTransfert(solvedInput,modeBox.Value,interpretationBox.Value);
                writeRows(S.rows); showAnswer(S.answers); copyText=S.copy;
                copyButton.Enable=~isempty(copyText); tabs.SelectedTab=answerTab; return
            end
            if strcmp(operationBox.Value,'Schéma fonctionnel')
                solveSchema();
                return
            end
            if strcmp(operationBox.Value,'Réponse fréquentielle')
                notch=strcmp(modeBox.Value,'Z') && strcmp(interpretationBox.Value,'coupeBande');
                if strcmp(modeBox.Value,'Z') && strcmp(interpretationBox.Value,'correction')
                    S=correctionFiltreZ(solvedInput,drawBox.Value);
                    zReplies=S.copies;
                    if ~isempty(zReplies)
                        copyBranch.Items=S.copyLabels; copyBranch.ItemsData=1:numel(zReplies); copyBranch.Value=1;
                        copyBranch.Visible='on'; answerGrid.RowHeight{2}=32;
                    end
                else
                    S=reponseFrequentielle(solvedInput,modeBox.Value,drawBox.Value,notch);
                end
                tracerReponseFrequentielle(S.plots);
                writeRows(S.rows); showAnswer(S.answers);
                copyText=S.copy; tabs.SelectedTab=answerTab; return
            end
            if strcmp(modeBox.Value,'Fourier') && strcmp(operationBox.Value,'Énergie') && ...
                    strcmp(interpretationBox.Value,'bande')
                [R,formula,~,copyText,bandPlot]=fourierEnergie(solvedInput,'bande',{},drawBox.Value);
                if ~isempty(bandPlot), tracerEnergieBande(bandPlot); end
                writeRows(R); showAnswer({formula}); tabs.SelectedTab=answerTab; return
            end
            if strcmp(modeBox.Value,'Fourier') && ismember(operationBox.Value,{'Inverse','Énergie'}) && ...
                    contains(solvedInput,';')
                error('Écris les valeurs directement dans la formule pour ce calcul.');
            end
            if strcmp(modeBox.Value,'Fourier') && strcmp(operationBox.Value,'Directe') && ...
                    ~isempty(regexp(solvedInput,';\s*(?:param|trace)\s*=','once'))
                error('Indique les valeurs directement dans la formule ou avec une affectation comme ; a=2.');
            end
            [raw,info]=optionsEnonce(solvedInput);
            if strcmp(modeBox.Value,'Z')
                if strcmp(operationBox.Value,'Équation aux différences')
                    solver=@equationDifferencesZ;
                    goal=interpretationBox.Value;
                    if ~strcmp(goal,'excitation'), solver=@(input) conversionRecurrenceZ(input,goal); end
                    S=solver(solvedInput);
                    if drawBox.Value && ~isempty(S.branches)
                        zPlot=S;
                        if ~isempty(info.plotValues)
                            try
                                plotInput=strjoin([{solvedInput} strcat('param=',info.plotValues)],';');
                                zPlot=solver(plotInput);
                            catch err
                                S.rows{end+1}={'text',['Paramètres de tracé : ' err.message]};
                            end
                        end
                        branchBox.Items={'n ≥ 0'}; branchBox.Value='n ≥ 0';
                        refreshZ([],[]);
                    end
                    writeRows(S.rows); showAnswer(S.answers);
                    copyText=S.copy; copyButton.Text='Copier';
                    tabs.SelectedTab=answerTab; return
                end
                if strcmp(operationBox.Value,'Réalisation de filtre')
                    solveFilterZ();
                    return
                end
                suiteType='impulsion';
                if strcmp(operationBox.Value,'Inverse'), suiteType=interpretationBox.Value; end
                S=transformeeZ(solvedInput,operationBox.Value,suiteType);
                if drawBox.Value
                    zPlot=S;
                    if ~isempty(info.plotValues)
                        plotInput=strjoin([{solvedInput} strcat('param=',info.plotValues)],';');
                        try
                            zPlot=transformeeZ(plotInput,operationBox.Value,suiteType);
                        catch err
                            S.rows{end+1}={'text',['Paramètres de tracé : ' err.message]};
                        end
                    end
                    labels=branchLabels(zPlot.branches);
                    branchBox.Items=labels; branchBox.Value=labels{1};
                    refreshZ([],[]);
                end
                writeRows(S.rows); showAnswer(S.answers); copyText=S.copy;
                copyButton.Text='Copier';
                zReplies=S.copies;
                if numel(zReplies)>1
                    copyBranch.Items=cellfun(@(label) ['Copier la branche · ' label], ...
                        branchLabels(S.branches),'UniformOutput',false);
                    copyBranch.ItemsData=1:numel(zReplies); copyBranch.Value=1;
                    copyBranch.Visible='on'; answerGrid.RowHeight{2}=32;
                end
                copyButton.Enable=~isempty(copyText);
                tabs.SelectedTab=answerTab; return
            end
            if strcmp(modeBox.Value,'Laplace')
                S=transformeeLaplace(solvedInput,operationBox.Value);
                if drawBox.Value
                    laplacePlot=S;
                    if ~isempty(info.plotValues)
                        plotInput=strjoin([{solvedInput} strcat('param=',info.plotValues)],';');
                        try
                            numeric=transformeeLaplace(plotInput,operationBox.Value);
                            assert(numel(numeric.branches)==numel(S.branches), ...
                                'Les paramètres de tracé changent le nombre de régions de convergence.');
                            laplacePlot=numeric;
                        catch err
                            S.rows{end+1}={'text',['Paramètres de tracé : ' err.message]};
                        end
                    end
                    labels={S.branches.selectorLabel};
                    branchBox.Items=labels; branchBox.Value=labels{1};
                    if numel(labels)>1
                        laplaceRocBox.Items=labels; laplaceRocBox.Value=labels{1};
                        rocGrid.RowHeight={32,'1x'}; laplaceRocBox.Visible='on';
                    end
                    try
                        refreshZ([],[]);
                    catch err
                        S.rows{end+1}={'text',['Graphiques · ' err.message]};
                    end
                end
                writeRows(S.rows); showAnswer(S.answers); copyText=S.copy;
                zReplies=S.copies;
                if numel(zReplies)>1
                    copyBranch.Items=strcat('Copier la branche · ',{S.branches.selectorLabel});
                    copyBranch.ItemsData=1:numel(zReplies); copyBranch.Value=1;
                    copyBranch.Visible='on'; answerGrid.RowHeight{2}=32;
                end
                copyButton.Enable=~isempty(copyText);
                tabs.SelectedTab=answerTab; return
            end
            if contains(raw,'@')
                raw=regexprep(raw,';\s*X\(w\)\s*=\s*','; X(omega)=');
                pairAt=strfind(raw,'; X(omega)=');
                if ~isempty(pairAt)
                    idx=pairAt(end);
                    raw=[raw(1:idx-1) regexprep(raw(idx:end),'\<w\>','omega')];
                end
            end
            info.drawn=strcmp(raw,lastDrawn);
            if isempty(raw)
                error('Entre d''abord l''equation fournie dans l''enonce.');
            end
            if strcmp(modeBox.Value,'Fourier') && strcmp(operationBox.Value,'Inverse')
                if drawBox.Value
                    [rows,formula,~,copyText,samplePlot]=fourierInverse(raw,info.parameters);
                    try
                        data=samplePlot();
                        if data.canPlot
                            plotInverseFourier(data);
                        else
                            rows=add(rows,'text','Pour tracer le signal, écris les valeurs numériques directement dans la formule.');
                        end
                    catch err
                        rows=add(rows,'text',['Graphiques · ' err.message]);
                    end
                else
                    [rows,formula,~,copyText]=fourierInverse(raw,info.parameters);
                end
                writeRows(rows); showAnswer({formula}); tabs.SelectedTab=answerTab;
                return
            end
            if strcmp(modeBox.Value,'Fourier') && strcmp(operationBox.Value,'Directe') && ...
                    ~isempty(regexp(raw,'^[^;]*\<x\([^;]+;\s*(?:X\((?:omega|w)\)|x\(t\))\s*=','once')) && ...
                    isempty(regexp(raw,'^\s*x\(t\)\s*\*\s*cos\(','once'))
                showProperties(raw,info); tabs.SelectedTab=answerTab; return
            end
            periodic=~isempty(regexp(raw,';\s*T\s*=','once'));
            if strcmp(modeBox.Value,'Fourier') && strcmp(operationBox.Value,'Directe')
                cardinal=paireCardinale(raw,info.parameters);
                if ~isempty(cardinal) && cardinal.squared
                    copyText=['X(omega)=' cardinal.spectrum];
                    writeRows(cardinal.rows); showAnswer({cardinal.formula});
                    tabs.SelectedTab=answerTab; return
                end
            end
            if strcmp(modeBox.Value,'Fourier') && strcmp(operationBox.Value,'Directe') && contains(raw,'*sinc(')
                temporal=raw;
                product=regexprep(raw,'\s+','');
                product=regexprep(product,'^[xy]\(t\)=','');
                cosine=regexp(product,'^\((.+)\)\*(cos\(.+\))$','tokens','once');
                if isempty(cosine)
                    cosine=regexp(product,'^(cos\(.+\))\*\((.+)\)$','tokens','once');
                    if ~isempty(cosine), cosine=fliplr(cosine); end
                end
                if ~isempty(cosine), temporal=cosine{1}; end
                baseSpectrum=fourierCardinalDirect(temporal);
                if ~isempty(baseSpectrum)
                    if isempty(cosine)
                        X=expressionSpectrale(baseSpectrum,sym('omega','real'),info.parameters);
                        formula=['X(\omega)=' latexCalcul(X)];
                        rows=etapeCalcul('Paires inversées par linéarité', ...
                            {paireFourier('Sinc'),paireFourier('Triangle'),paireFourier('Dualité'),paireFourier('Modulation')}, ...
                            {},{formula});
                        copyText=['X(w)=' baseSpectrum];
                        writeRows(rows); showAnswer({formula});
                        tabs.SelectedTab=answerTab; return
                    end
                    raw=['x(t)*' cosine{2} '; X(w)=' baseSpectrum];
                end
            end
            legacyPair=~isempty(regexp(raw,';\s*X\(omega\)\s*=\s*[^;]+$','once')) && ...
                isempty(regexp(raw,'(?:rect|trian)\s*\(','once'));
            modulated=strcmp(modeBox.Value,'Fourier') && strcmp(operationBox.Value,'Directe') && ~legacyPair && ...
                (~isempty(regexp(raw,'(^\s*[Xx]\((?:t|w|omega)\)|\<w\>).*\\?\*\s*cos\(','once')) || ...
                ~isempty(regexp(raw,'^\s*cos\([^;]+\)\s*;','once')));
            if strcmp(modeBox.Value,'Fourier') && strcmp(operationBox.Value,'Directe') && ~periodic && ~modulated && ~contains(raw,'@') && ...
                    (~isempty(regexp(raw,';\s*a\s*=|pente\(','once')) || ...
                     (~isempty(regexp(raw,'(?:rect|trian|delta)\(','once')) && contains(raw,'u(')) || ...
                     ~isempty(regexp(raw,'^\s*[+-]?(?:[\d.]+\*)?u\(t[+\-\d.]*\)\s*$','once')) || info.drawn)
                [R,answers,data]=fourierSignalDessine(raw);
                writeRows(R); showAnswer(answers); tabs.SelectedTab=answerTab;
                copyText=data.copyText;
                copyButton.Enable='on';
                if drawBox.Value
                    plot(graphAx,data.time(1,:),data.time(2,:));
                    title(graphAx,'Signal temporel');
                    xlabel(graphAx,'t (s)'); ylabel(graphAx,'Amplitude'); grid(graphAx,'on');
                    if ~isempty(data.impulses)
                        hold(graphAx,'on'); stem(graphAx,data.impulses(:,1),data.impulses(:,2),'filled'); hold(graphAx,'off');
                    end
                    plotSpectrum(data.w,data.X);
                end
                return
            end
            if strcmp(modeBox.Value,'Fourier') && strcmp(operationBox.Value,'Directe') && contains(raw,'@') && ~legacyPair
                try
                    [R,formula]=fourierConvolution(raw,info.parameters);
                    writeRows(R); showAnswer({formula});
                catch
                    showProperties(raw,info);
                end
                tabs.SelectedTab=answerTab; return
            end
            if modulated || (periodic && strcmp(modeBox.Value,'Fourier') && strcmp(operationBox.Value,'Directe'))
                if modulated
                    try
                        [R,answers,data,copyText]=fourierModulation(raw,info.parameters);
                    catch original
                        if isempty(regexp(raw,';\s*X\((?:w|omega)\)\s*=','once')), rethrow(original); end
                        showProperties(raw,info); tabs.SelectedTab=answerTab; return
                    end
                else
                    [R,answers,data]=fourierPeriodisation(raw);
                end
                writeRows(R);
                showAnswer(answers);
                tabs.SelectedTab=answerTab;
                if drawBox.Value && ~isempty(data.time)
                    plot(graphAx,data.time(1,:),data.time(2:end,:)); grid(graphAx,'on');
                    if size(data.time,1)==3, legend(graphAx,{'Partie réelle','Partie imaginaire'}); end
                    title(graphAx,'Signal temporel sur la fenêtre demandée'); xlabel(graphAx,'t (s)');
                end
                if drawBox.Value && ~isempty(data.spectrum)
                    configureSpectrum(1);
                    if data.discrete
                        stem(axesSpec(1),data.spectrum(1,:),data.spectrum(2,:));
                        ylabel(axesSpec(1),'Module des poids des raies');
                    else
                        plot(axesSpec(1),data.spectrum(1,:),data.spectrum(2,:));
                        ylabel(axesSpec(1),'Module du spectre');
                    end
                    xlabel(axesSpec(1),'ω (rad/s)'); grid(axesSpec(1),'on');
                end
                return
            end
            if ismember(operationBox.Value,{'Échantillonnage','Comparer les spectres'})
                if strcmp(operationBox.Value,'Comparer les spectres')
                    [R,curves]=comparerSpectres(raw);
                    answers={};
                    configureSpectrum(numel(curves));
                else
                    [R,curves,answers,copyText]=fourierEchantillonnage(raw,operationBox.Value,info.parameters,drawBox.Value);
                    if drawBox.Value && ~isempty(curves), configureSpectrum(4); end
                end
                copyButton.Enable='on';
                writeRows(R);
                if ~isempty(answers)
                    showAnswer(answers);
                end
                tabs.SelectedTab=answerTab;
                if drawBox.Value
                    for k=1:numel(curves)
                        if isfield(curves,'discrete') && curves(k).discrete
                            traces=stem(axesSpec(k),curves(k).w,curves(k).y,'LineWidth',1.5);
                        else
                            traces=plot(axesSpec(k),curves(k).w,curves(k).y,'LineWidth',1.5);
                        end
                        title(axesSpec(k),curves(k).title,'Interpreter','none');
                        if isfield(curves,'xLabel') && isstruct(curves(k).xLabel)
                            ax=axesSpec(k);
                            axisLabels=curves(k).xLabel;
                            set(traces,'Color',[.15 .15 .15],'LineWidth',1);
                            xlabel(ax,'\omega','Interpreter','tex');
                            ordinate='X_e(\omega)';
                            if isfield(axisLabels,'ordinate'), ordinate=axisLabels.ordinate; end
                            ylabel(ax,ordinate,'Interpreter','tex');
                            ax.XTick=axisLabels.ticks;
                            ax.XTickLabel=axisLabels.labels;
                            ax.TickLabelInterpreter='latex';
                            ax.YTick=[];
                            if ~isempty(axisLabels.height)
                                ax.YTick=1;
                                ax.YTickLabel={axisLabels.height};
                            end
                            ax.XAxisLocation='origin';
                            ax.YAxisLocation='origin';
                            box(ax,'off');
                            grid(ax,'off');
                            for replica=1:numel(axisLabels.centers)
                                [~,centerIndex]=min(abs(curves(k).w(:,replica)-axisLabels.centers(replica)));
                                height=curves(k).y(centerIndex,replica);
                                if height~=0
                                    line(ax,[axisLabels.centers(replica) axisLabels.centers(replica)],[0 height], ...
                                        'LineStyle','--','Color',[.45 .45 .45]);
                                end
                            end
                            continue
                        elseif isfield(curves,'xLabel')
                            xlabel(axesSpec(k),curves(k).xLabel); ylabel(axesSpec(k),curves(k).yLabel);
                        else
                            xlabel(axesSpec(k),'ω / ω₀'); ylabel(axesSpec(k),'Spectre / hauteur d’une copie');
                        end
                        grid(axesSpec(k),'on');
                    end
                    if ~isempty(curves) && strcmp(operationBox.Value,'Comparer les spectres')
                        tabs.SelectedTab=spectraTab;
                    end
                end
                if isempty(answers)
                    answer.Interpreter='none';
                    answer.Text='Les courbes comparées sont dans l’onglet Spectre de Fourier.';
                end
                return
            end
            if strcmp(operationBox.Value,'Énergie')
                [R,formula,curve,copyText]=fourierEnergie(raw,interpretationBox.Value,info.parameters,drawBox.Value);
                if ~isempty(curve)
                    configureSpectrum(1);
                    plot(axesSpec(1),curve(1,:),curve(2,:));
                    title(axesSpec(1),'Densité spectrale d’énergie');
                    xlabel(axesSpec(1),'ω (rad/s)'); ylabel(axesSpec(1),'P_D(ω)'); grid(axesSpec(1),'on');
                end
                writeRows(R); showAnswer({formula}); tabs.SelectedTab=answerTab; return
            end
            if strcmp(modeBox.Value,'Fourier') && strcmp(operationBox.Value,'Directe') && ...
                    ~isempty(regexpi(raw,'rect|trian|sinc|(?:u|echelon)\([^)]*\)\s*-\s*(?:u|echelon)\(','once'))
                try
                    solveWindows(raw,info);
                catch
                    showProperties(raw,info);
                end
                tabs.SelectedTab=answerTab;
                return;
            end
            if strcmp(modeBox.Value,'Fourier') && strcmp(operationBox.Value,'Directe') && isempty(info.support) && ...
                    (~isempty(regexpi(raw,'exp\s*\(|(?:delta|dirac|δ|diff|conv)\s*\(|;','once')) || ...
                    (~isempty(regexp(raw,'\)\s*\*\s*(?:sin|cos)\s*\(','once')) && ...
                     numel(regexp(raw,'(?:sin|cos)\s*\('))>1) || ...
                    (~isempty(regexp(raw,'(?:sin|cos)\s*\(','once')) && ...
                     ~isempty(regexp(raw,'(?:\<t\s*\*|\)\s*\^\s*\d+|\)\s*\*\s*t\>)','once'))))
                showProperties(raw,info); tabs.SelectedTab=answerTab; return
            end
            [E,t,n,s,z,w]=parseExpression(raw,info);
            if strcmp(operationBox.Value,'Directe')
                try
                    R=solveDirect(E,info,t,n,s,z,w);
                catch original
                    if ~strcmp(modeBox.Value,'Fourier') || ~isempty(info.support), rethrow(original); end
                    showProperties(raw,info); tabs.SelectedTab=answerTab; return
                end
            else
                R=solveInverse(E,info,z);
            end
            writeRows(R);
            tabs.SelectedTab=textTab;
        catch ME
            writeRows({{'title','Resolution impossible avec les donnees actuelles'}, ...
                {'text',ME.message}, ...
                {'text','Ajoute seulement les informations presentes dans l''enonce. Aucune ROC ni hypothese n''est devinee.'}});
            tabs.SelectedTab=textTab;
            resultStatus.Text='Saisie à vérifier'; resultStatus.FontColor=palette.error;
            answer.Interpreter='none'; answer.Text='Consultez l’onglet Démarche pour corriger la saisie.';
        end
    end
    function copyAnswer(~,~)
        if numel(zReplies)>1, copyText=zReplies{copyBranch.Value}; end
        if isempty(copyText), clipboard('copy',solvedInput); else, clipboard('copy',copyText); end
        copyButton.Text='Copié';
    end
    function showAnswer(answers)
        answer.Interpreter='latex';
        answer.Text=cellfun(@(eq) ['$' notationCours(eq) '$'],answers,'UniformOutput',false);
        [heights,fonts]=cellfun(@equationSize,answers);
        answer.FontSize=min(fonts);
        answerGrid.RowHeight{3}=sum(heights);
    end

    function [height,fontSize]=equationSize(txt)
        % Les fractions imbriquées et les tableaux dépassent une ligne standard.
        depth=0; tallest=0; fractions=[];
        for i=1:numel(txt)
            if startsWith(txt(i:end),'\frac'), fractions(end+1)=depth; end %#ok<AGROW>
            if txt(i)=='{', depth=depth+1; end
            if txt(i)=='}'
                depth=depth-1;
                tallest=max(tallest,numel(fractions));
                if i<numel(txt) && txt(i+1)=='{', continue; end
                fractions(fractions>=depth)=[];
            end
        end
        visible=regexprep(txt,'\\[a-zA-Z]+|[{}]','');
        fontSize=max(12,min(20,floor(1600/max(1,numel(visible)))));
        height=64+38*tallest+30*count(txt,'\\');
    end

    function refreshZ(source,~)
        if ~isempty(schemaRoc) && isequal(source,laplaceRocBox)
            tracerExempleSchema();
            return
        end
        if isempty(zPlot) && isempty(laplacePlot), return; end
        updateMap=~isequal(source,componentBox);
        if isempty(laplacePlot)
            idx=find(strcmp(branchBox.Items,branchBox.Value),1);
            tracerZ(graphAx,rocAx,zPlot,idx,componentBox.Value,updateMap);
        else
            if updateMap && strcmp(laplaceRocBox.Visible,'on')
                if isequal(source,laplaceRocBox)
                    branchBox.Value=laplaceRocBox.Value;
                else
                    laplaceRocBox.Value=branchBox.Value;
                end
            end
            idx=find(strcmp(branchBox.Items,branchBox.Value),1);
            tracerLaplace(graphAx,rocAx,laplacePlot,idx,componentBox.Value,updateMap);
        end
    end

    function solveFilterZ()
        if ~isempty(blocksTab), delete(blocksTab); blocksTab=[]; end
        selected=formNames([formBoxes.Value]);
        assert(~isempty(selected),'Cocher au moins une forme de réalisation.');
        [H,forms,formula]=realisationFiltreZ(solvedInput,selected);
        rows={{'text','Réalisation causale au repos initial.'}};
        blocksTab=uitab(tabs,'Title','Schémas en blocs');
        blockLayout=uigridlayout(blocksTab,[1 1]);
        blockTabs=uitabgroup(blockLayout);
        for i=1:numel(forms)
            form=forms(i);
            rows{end+1}={'title',form.nom};
            rows{end+1}={'eq',form.formule};
            rows=[rows cellfun(@(t){'eq',t},form.detail,'UniformOutput',false)]; %#ok<AGROW>
            tab=uitab(blockTabs,'Title',form.nom);
            tracerRealisationZ(tab,form);
        end
        rows{end+1}={'eq',formula};
        writeRows(rows); showAnswer({formula}); tabs.SelectedTab=blocksTab;
        copyText=['H(z)=' char(H)]; copyButton.Text='Copier';
    end

    function solveSchema()
        domain=lower(modeBox.Value);
        selected=[schemaChecks.Value];
        if strcmp(domain,'z'), selected(4:5)=false; end
        if ~any(selected), error('Coche au moins un résultat.'); end
        parameter='';
        if selected(5), parameter=equationBox.Value; end
        entry=savedSchemas.(domain);
        visualize=drawBox.Value && any(selected(2:3));
        key={selected,strtrim(parameter),visualize};
        cached=isequal(entry.key,key);
        if cached
            S=entry.result;
        else
            S=resoudreSchemaBlocs(entry.data,schemaKeys(selected),parameter,visualize);
            entry.key=key; entry.result=S;
            savedSchemas.(domain)=entry;
        end
        writeRows(S.rows); showAnswer(S.answers); copyText=S.copy;
        if ~isempty(S.stability) && ~isempty(S.stability.examples)
            schemaRoc=S.stability;
            schemaRocCache=cell(1,numel(schemaRoc.examples));
            laplaceRocBox.Items={schemaRoc.examples.label};
            laplaceRocBox.Value=laplaceRocBox.Items{1};
            laplaceRocBox.Tooltip='Exemple numérique pour le cas sélectionné';
            rocGrid.RowHeight={32,'1x'};
            laplaceRocBox.Visible='on';
        end
        tabs.SelectedTab=textTab;
        if selected(1) && ~selected(5), tabs.SelectedTab=answerTab; end
        hasPlots=~isempty(S.trace);
        if ~isempty(blocksTab) && (~cached || ~hasPlots), delete(blocksTab); blocksTab=[]; end
        if hasPlots && isempty(blocksTab)
            blocksTab=uitab(tabs,'Title','Réduction du schéma');
            parcourirReductionSchema(blocksTab,entry.data,S.trace);
        end
        if hasPlots, tabs.SelectedTab=blocksTab; end
    end

    function tracerExempleSchema()
        idx=find(strcmp(laplaceRocBox.Items,laplaceRocBox.Value),1);
        if isempty(idx), return; end
        example=schemaRoc.examples(idx);
        H=schemaRoc.H;
        label=example.label;
        try
            if isempty(schemaRocCache{idx})
                if ~isempty(schemaRoc.parameter)
                    H=simplifyFraction(subs(H,schemaRoc.parameter,example.value));
                end
                schemaRocCache{idx}=racinesLaplace(H,schemaRoc.variable,false);
            end
            if ~isempty(schemaRoc.parameter)
                label=[label ' · exemple ' char(schemaRoc.parameter) ' = ' char(example.value)];
            end
            cla(rocAx,'reset'); styleAxes(rocAx);
            tracerCarteLaplace(rocAx,schemaRocCache{idx},example.bounds);
            limits=double(example.bounds);
            if all(isfinite(limits))
                region=[char(example.bounds(1)) ' < Re(s) < ' char(example.bounds(2))];
            elseif isfinite(limits(1))
                region=['Re(s) > ' char(example.bounds(1))];
            elseif isfinite(limits(2))
                region=['Re(s) < ' char(example.bounds(2))];
            else
                region='Tout le plan s';
            end
            title(rocAx,{label,['RdC · ' region]},'Interpreter','none');
        catch err
            cla(rocAx);
            title(rocAx,['Exemple non traçable · ' err.message],'Interpreter','none');
        end
    end

    function labels=branchLabels(branches)
        labels=cell(1,numel(branches));
        for i=1:numel(branches)
            label=branches(i).displayLabel;
            label=regexprep(label,'\\appDecimal\{((?:[^{}]|\{[^{}]*\})*)\}','$1');
            label=strrep(label,'{,}',',');
            label=strrep(label,'\quad',' ');
            label=regexprep(label,'\\mathrm\{([^{}]*)\}','$1');
            label=strrep(strrep(label,'\infty','∞'),'\forall\,z','tout z');
            label=regexprep(label,'\\frac\{([^{}]+)\}\{([^{}]+)\}','$1/$2');
            labels{i}=strrep(strrep(label,'\left',''),'\right','');
        end
        if numel(unique(labels))<numel(labels)
            for i=1:numel(labels), labels{i}=sprintf('%d · %s',i,labels{i}); end
        end
    end

    function tabChanged(~,event)
        if ~isempty(schemaRoc) && isequal(event.NewValue,rocTab) && isempty(rocAx.Children)
            tracerExempleSchema();
        end
        if ~isempty(spectrumGrid) && isequal(event.NewValue,spectraTab) && isempty(axesSpec) && ...
                ~strcmp(operationBox.Value,'Réponse fréquentielle')
            configureSpectrum(4);
        end
    end

    function tracerReponseFrequentielle(plots)
        if isempty(plots), return; end
        configureSpectrum(numel(plots));
        for k=1:numel(plots)
            P=plots{k}; ax=axesSpec(k);
            legend(ax,'off');
            hold(ax,'on');
            plot(ax,P.x,P.y,'DisplayName',P.title);
            if ~isempty(P.extra)
                plot(ax,P.x,P.extra,'--','DisplayName','Asymptotes');
                legend(ax,'show','Location','best');
            end
            if ~isempty(P.lines)
                stem(ax,P.lines(:,1),P.lines(:,2),'filled','DisplayName','Poids des raies');
                legend(ax,'show','Location','best');
            end
            hold(ax,'off'); grid(ax,'on');
            if P.log, ax.XScale='log'; else, ax.XScale='linear'; end
            title(ax,P.title); xlabel(ax,P.xlabel); ylabel(ax,P.ylabel);
        end
    end

    function tracerEnergieBande(P)
        configureSpectrum(1);
        ax=axesSpec(1); ax.XScale='linear';
        hold(ax,'on');
        for k=1:size(P.bands,1)
            idx=P.w>=P.bands(k,1) & P.w<=P.bands(k,2);
            area(ax,P.w(idx),P.density(idx),'FaceAlpha',0.22,'EdgeColor','none');
        end
        plot(ax,P.w,P.density);
        hold(ax,'off'); grid(ax,'on');
        title(ax,'Densité et bandes intégrées');
        xlabel(ax,'ω (rad/s)'); ylabel(ax,'K |X(ω)|² / (2π)');
    end

    function configureSpectrum(count)
        if numel(axesSpec)==count, return; end
        delete(axesSpec);
        columns=min(2,count);
        spectrumGrid.ColumnWidth=repmat({'1x'},1,columns);
        spectrumGrid.RowHeight=repmat({240},1,ceil(count/columns));
        if count<=4, spectrumGrid.RowHeight(:)={'1x'}; end
        spectrumGrid.Scrollable=count>4;
        axesSpec=gobjects(1,count);
        for k=1:count
            axesSpec(k)=uiaxes(spectrumGrid); styleAxes(axesSpec(k));
        end
    end
    function showProperties(raw,info)
        [xp,X,steps,conditions,impulses,spectrumLatex]=fourierProprietes(raw,info.parameters);
        copyText=['X(w)=' char(subs(X,sym('omega','real'),sym('w')))];
        if contains(raw,';'), lhs='y'; else, lhs='x'; end
        R=steps;
        for k=1:numel(conditions), R=add(R,'eq',conditions{k}); end
        R=add(R,'title','Résultat');
        formula=[upper(lhs) '(\omega)=' spectrumLatex];
        R=add(R,'eq',formula);
        if drawBox.Value
            try
                F=X;
                if ~isempty(info.plotValues)
                    [xp,F,~,~,impulses]=fourierProprietes(raw,[info.parameters info.plotValues]);
                end
                t=sym('t','real'); omega=sym('omega','real');
                span=[-8 8];
                if ~isempty(info.plotRange)
                    span=str2double(split(info.plotRange,','));
                    if numel(span)~=2 || any(~isfinite(span)) || span(2)<=span(1)
                        error('Saisir deux bornes temporelles croissantes, séparées par une virgule.');
                    end
                elseif ~isempty(impulses)
                    edge=max(1,max(abs(double(impulses(:,1))))); span=[-edge edge]*1.25;
                end
                if ~isempty(setdiff(symvar(xp),t)) || ~isempty(setdiff(symvar(F),omega))
                    error('Ajouter des valeurs de tracé pour les paramètres libres.');
                end
                ts=linspace(span(1),span(2),2401); ws=linspace(-20,20,2401);
                if isempty(xp)
                    R=add(R,'text','Le spectre fourni permet de calculer le résultat directement en fréquence.');
                elseif ~isempty(impulses)
                    stem(graphAx,double(impulses(:,1)),double(impulses(:,2)));
                    ylabel(graphAx,'Poids des impulsions');
                else
                    nodes=findSymType(xp,'dirac');
                    smooth=xp;
                    for node=reshape(nodes,1,[]), smooth=subs(smooth,node,0); end
                    fn=matlabFunction(smooth,'Vars',t);
                    plot(graphAx,ts,fn(ts)+zeros(size(ts)));
                    ylabel(graphAx,[lhs '(t)']);
                    if ~isempty(nodes)
                        R=add(R,'text','Le tracé temporel montre la partie régulière. Les Dirac et leurs dérivées figurent dans la formule.');
                    end
                end
                xlabel(graphAx,'t (s)'); xlim(graphAx,span); grid(graphAx,'on');
                if ~isempty(findSymType(F,'dirac'))
                    [pure,centers,weights]=fourierRaiesSimples(F,omega);
                    if ~pure, error('Tracé des distributions mixtes ou dérivées non disponible.'); end
                    configureSpectrum(4);
                    values={abs(weights),angle(weights),real(weights),imag(weights)};
                    titles={'Module','Phase (rad)','Partie réelle','Partie imaginaire'};
                    for k=1:4
                        stem(axesSpec(k),double(centers),double(values{k}));
                        title(axesSpec(k),titles{k}); xlabel(axesSpec(k),'ω (rad/s)'); grid(axesSpec(k),'on');
                    end
                else
                    fn=matlabFunction(F,'Vars',omega); values=fn(ws)+zeros(size(ws));
                    plotSpectrum(ws,values);
                end
            catch err
                R=add(R,'text',['Graphiques : ' err.message]);
            end
        end
        writeRows(R);
        showAnswer({formula});
    end

    function plotSpectrum(w,X)
        configureSpectrum(4);
        phase=angle(X); phase(abs(X)<=max(abs(X))*1e-10)=NaN;
        data={abs(X),phase,real(X),imag(X)};
        labels={'Module','Phase (rad)','Partie réelle','Partie imaginaire'};
        for k=1:4
            plot(axesSpec(k),w,data{k}); title(axesSpec(k),labels{k});
            xlabel(axesSpec(k),'ω (rad/s)'); grid(axesSpec(k),'on');
        end
    end

    function plotInverseFourier(data)
        plot(graphAx,data.t,real(data.x),'DisplayName','Partie réelle');
        hold(graphAx,'on');
        if any(imag(data.x)~=0)
            plot(graphAx,data.t,imag(data.x),'DisplayName','Partie imaginaire');
            legend(graphAx,'show');
        end
        for impulse=data.temporalImpulses.'
            stem(graphAx,real(impulse(1)),real(impulse(2)),'DisplayName','Poids réel');
            if imag(impulse(2))~=0
                stem(graphAx,real(impulse(1)),imag(impulse(2)),'DisplayName','Poids imaginaire');
                legend(graphAx,'show');
            end
        end
        hold(graphAx,'off'); grid(graphAx,'on');
        xlabel(graphAx,'t (s)'); title(graphAx,'Signal reconstruit');
        plotSpectrum(data.w,data.X);
        if ~isempty(data.spectralImpulses)
            freqs=real(data.spectralImpulses(:,1));
            weights=data.spectralImpulses(:,2);
            values={abs(weights),angle(weights),real(weights),imag(weights)};
            for idx=1:numel(axesSpec)
                hold(axesSpec(idx),'on');
                stem(axesSpec(idx),freqs,values{idx},'filled');
                hold(axesSpec(idx),'off');
            end
        end
    end

    function solveWindows(raw,info)
        if ~isempty(info.support), error('La fenêtre définit déjà le support. Saisir une fenêtre par intervalle.'); end
        sol=fourierFenetres(raw,info.parameters,false);
        [~,spectrumInput]=spectreFenetres(sol);
        copyText=['X(omega)=' spectrumInput];
        pieces=arrayfun(@(term) latexFenetre(struct('terms',term)),sol.terms,'UniformOutput',false);
        R=demarcheFormes(sol.terms,pieces,'X');
        if drawBox.Value
            try
                preview=sol;
                if ~isempty(info.plotValues)
                    preview=fourierFenetres(raw,[info.parameters info.plotValues],false);
                end
                terms=preview.terms; widths=double([terms.width]); centers=double([terms.center]);
                cardinal=strcmp({terms.shape},'sinc');
                durations=widths; durations(cardinal)=12*pi./widths(cardinal);
                span=[min(centers-durations/2),max(centers+durations/2)];
                span=span+[-1 1]*diff(span)/8;
                if ~isempty(info.plotRange)
                    span=str2double(split(info.plotRange,','));
                    if numel(span)~=2 || any(~isfinite(span)) || span(2)<=span(1)
                        error('Intervalle temporel attendu : début,fin en secondes.');
                    end
                end
                t=linspace(span(1),span(2),2401);
                bound=max([abs(double([terms.freq]))+8*pi./durations, 1.5*widths(cardinal)]);
                w=linspace(-bound,bound,2401); [x,X]=fourierCourbes(terms,t,w);
                plot(graphAx,t,x); xlabel(graphAx,'t (s)'); ylabel(graphAx,'x(t)'); grid(graphAx,'on');
                plotSpectrum(w,X);
            catch err
                symbols=symvar([sol.terms.width sol.terms.amp sol.terms.center sol.terms.freq]);
                if ~isempty(symbols) && isempty(info.plotValues)
                    message=['Pour tracer, ajouter une valeur de tracé pour ' strjoin(arrayfun(@char,symbols,'UniformOutput',false),', ') '.'];
                else, message=err.message; end
                R=add(R,'text',['Graphique : ' message]);
            end
        end
        writeRows(R);
    end
    function [E,t,n,s,z,w]=parseExpression(raw,info)
        t=sym('t','real'); n=sym('n','integer');
        s=sym('s'); z=sym('z'); w=sym('omega','real');
        if contains(raw,'=')
            p=split(string(raw),'=');
            % Autorise un prefixe x(t)=, X(z)=, etc.
            if numel(p)==2 && (contains(p(1),'x(') || contains(p(1),'X(') || contains(p(1),'x['))
                raw=char(p(2));
            end
        end
        raw=regexprep(raw,'(?<![A-Za-z0-9_])u\[([^\]]+)\]','heaviside($1)');
        raw=regexprep(raw,'(?<![A-Za-z0-9_])u\(','heaviside(');
        raw=strrep(raw,'δ','dirac');
        E=expressionRationnelleZ(raw);
        for jj=1:numel(info.parameters)
            parts=split(string(info.parameters{jj}),'=');
            if numel(parts)~=2
                error('Parametre connu : utilise par exemple a=5.');
            end
            name=strtrim(char(parts(1)));
            if isempty(regexp(name,'^[A-Za-z][A-Za-z0-9_]*$','once'))
                error('Nom de parametre invalide. Exemple : a=5.');
            end
            E=subs(E,sym(name),expressionRationnelleZ(char(parts(2))));
        end
        E=simplify(E);
    end

    % --------------------------------------------------------------
    % DIRECTE : IDENTIFICATION DES PAIRES (PAS D'INTEGRALES)
    % --------------------------------------------------------------
    function R=solveDirect(E,info,t,n,s,z,w)
        mode=modeBox.Value;
        if strcmp(mode,'Z')
            v=n; out='X(z)';
            if has(E,t), error('Pour la transformee en Z, utilise n comme variable de la suite.');end
        else
            v=t;
            if has(E,n), error('Pour Fourier/Laplace, utilise t comme variable du signal.');end
            if strcmp(mode,'Fourier'), out='X(\omega)';
            else, out='X(s)';end
        end
        R={};
        support=normalizeSupport(info.support,v,E);
        [y,~]=removeStep(E,v,support);
        if contains(char(y),'heaviside(')
            error('Le signal comporte plusieurs echelons/decalages : cette decomposition sera ajoutee ensuite.');
        end
        if strcmp(mode,'Z')
            [ok,C,a]=detectGeometric(y,n);
            if ~ok, error('Forme Z non reconnue par le prototype : pour commencer, utiliser C*a^n avec un support causal/anticausal.'); end
            if isempty(support)
                error(['La suite C*a^n sur tous les entiers n''a pas de ROC bilaterale. ', ...
                    'Si l''enonce donne u[n] ou un support, indique-le.']);
            end
            if strcmp(support,'n>=0')
                X=simplify(C/(1-a/z));
                roc=['|z|>|' char(a) '|'];
                reference='a^n u[n]\longleftrightarrow\frac{1}{1-az^{-1}}';

            elseif strcmp(support,'n<=-1')
                X=simplify(-C/(1-a/z));
                roc=['|z|<|' char(a) '|'];
                reference='-a^n u[-n-1]\longleftrightarrow\frac{1}{1-az^{-1}}';

            else
                error('Pour cet exemple Z, le support doit etre n>=0 ou n<=-1.');
            end
            R=etapeCalcul('Suite géométrique',{reference},{['C=' latexCalcul(C) ',\quad a=' latexCalcul(a)]}, ...
                {[out '=' latexCalcul(X)],roc});
            if drawBox.Value, drawDirectSignal(E,info,n);end
            return;
        end

        [ok,C,c]=detectExponential(y,t);
        if ok
            if isempty(support)
                error(['Une exponentielle C*exp(c*t) sur tout R n''a pas, en general, ', ...
                    'de transformee de Fourier/Laplace bilaterale convergente. ', ...
                    'Indique u(t) ou le support uniquement si l''enonce le precise.']);
            end
            if ~ismember(support,{'t>=0','t<=0'})
                error('Support actuellement reconnu : t>=0 ou t<=0.');
            end
            if strcmp(mode,'Fourier')
                if strcmp(support,'t>=0')
                    X=simplify(C/(-c+1i*w));
                    cond='Re(c)<0';
                else
                    X=simplify(C/(c-1i*w));
                    cond='Re(c)>0';
                end
                convergenceCheck(c,cond);
            else
                if strcmp(support,'t>=0')
                    X=simplify(C/(s-c));
                    roc=['\operatorname{Re}(s)>' latexCalcul(real(c))];
                else
                    X=simplify(-C/(s-c));
                    roc=['\operatorname{Re}(s)<' latexCalcul(real(c))];
                end
            end
            vout='s'; if strcmp(mode,'Fourier'), vout='j\omega'; end
            gain=''; if strcmp(support,'t<=0'), gain='-'; end
            pair=['e^{ct}u(' chooseSign(support) 't)\longleftrightarrow ' gain '\frac{1}{' vout '-c}'];
            R=etapeCalcul('Exponentielle unilatérale',{pair},{['C=' latexCalcul(C) ',\quad c=' latexCalcul(c)]},{[out '=' latexCalcul(X)]});
            if strcmp(mode,'Fourier'), R=add(R,'text',cond); else, R=add(R,'eq',mentionBornes(roc)); end
            if drawBox.Value, drawDirectSignal(E,info,t);end
            return;
        end

        [ok,A,B,omega]=detectSinusoid(y,t);
        if ok
            params=['A=' latexCalcul(A) ',\quad B=' latexCalcul(B) ',\quad\omega_0=' latexCalcul(omega)];
            R=add(R,'title','Sinusoïdes et linéarité');

            if strcmp(mode,'Laplace')
                if ~strcmp(support,'t>=0')
                    error('Paire sinus/cosinus de Laplace prevue ici pour le support t>=0.');
                end
                X=simplify((A*s+B*omega)/(s^2+omega^2));
                R=add(R,'eq','u(t)[A\cos(\omega_0t)+B\sin(\omega_0t)]\longleftrightarrow\frac{As+B\omega_0}{s^2+\omega_0^2}');
                R=add(R,'eq',params);
                R=add(R,'eq',[out '=' latexCalcul(X)]);
                R=add(R,'text','ROC : Re(s)>0 (si frequence reelle non nulle).');
            else
                if ~isempty(support)
                    error('Fourier d''une sinusoide tronquee : pas encore pris en charge dans ce prototype.');
                end
                X=sym(pi)*(A*(dirac(w-omega)+dirac(w+omega)) ...
                    +B/1i*(dirac(w-omega)-dirac(w+omega)));
                if ~isequal(A,sym(0)), R=add(R,'title','Cosinus'); R=add(R,'eq',paireFourier('Cosinus')); end
                if ~isequal(B,sym(0)), R=add(R,'title','Sinus'); R=add(R,'eq',paireFourier('Sinus')); end
                R=add(R,'eq',params);
                R=add(R,'eq',[out '=' latexCalcul(X)]);
            end
            if drawBox.Value, drawDirectSignal(E,info,t);end
            return;
        end
        error('Expression non reconnue par cette premiere bibliotheque de regles. Il faut ajouter la propriete ou la paire correspondante au TP.');
    end
    function sgn=chooseSign(sup)
        if strcmp(sup,'t>=0'), sgn=''; else, sgn='-';end
    end
    function sup=normalizeSupport(infoSup,v,E)
        txt=lower(regexprep(infoSup,'\s+',''));
        txt=strrep(txt,'≥','>='); txt=strrep(txt,'≤','<=');
        if isempty(txt)
            if char(v)=='n' %#ok<BDSCA>
                if has(E,heaviside(v)), sup='n>=0';
                elseif has(E,heaviside(-v-1)), sup='n<=-1';
                else, sup='';end
            else
                if has(E,heaviside(v)), sup='t>=0';
                elseif has(E,heaviside(-v)), sup='t<=0';
                else, sup='';end
            end
        elseif ismember(txt,{'t>=0','causal','causale'}) && char(v)=='t'
            sup='t>=0';
        elseif ismember(txt,{'t<=0','anticausal','anticausale'}) && char(v)=='t'
            sup='t<=0';
        elseif ismember(txt,{'n>=0','causal','causale'}) && char(v)=='n'
            sup='n>=0';
        elseif ismember(txt,{'n<=-1','n<0','anticausal','anticausale'}) && char(v)=='n'
            sup='n<=-1';
        else
            error('Support non reconnu : utilise t>=0, t<=0, n>=0 ou n<=-1.');
        end
    end
    function [y,hasStep]=removeStep(E,v,support)
        hasStep=false; y=E;
        if isempty(support), return;end
        switch support
            case {'t>=0','n>=0'}, h=heaviside(v);
            case 't<=0', h=heaviside(-v);
            case 'n<=-1', h=heaviside(-v-1);
        end
        if has(E,h)
            y=simplify(E/h);
            hasStep=true;
        end
    end
    function [ok,A,c]=detectExponential(y,t)
        ok=false; A=sym(0); c=sym(0);
        try
            c=simplify(diff(y,t)/y);
            if has(c,t),return;end
            A=simplify(subs(y,t,0));
            ok=isAlways(simplify(y-A*exp(c*t))==0);
        catch, ok=false;end
    end
    function [ok,A,c]=detectGeometric(y,n)
        ok=false; A=sym(0); c=sym(0);
        try
            c=simplify(subs(y,n,n+1)/y);
            if has(c,n),return;end
            A=simplify(subs(y,n,0));
            ok=isAlways(simplify(y-A*c^n)==0);
        catch,ok=false;end
    end
    function [ok,A,B,omega]=detectSinusoid(y,t)
        ok=false; A=sym(0); B=sym(0); omega=sym(0);
        try
            k=simplify(-diff(y,t,2)/y);
            if has(k,t)||isAlways(k==0),return;end
            omega=simplify(sqrt(k));
            A=simplify(subs(y,t,0));
            B=simplify(subs(diff(y,t),t,0)/omega);
            ok=isAlways(simplify(y-A*cos(omega*t)-B*sin(omega*t))==0);
        catch,ok=false;end
    end
    function convergenceCheck(c,condition)
        if ~isempty(symvar(c)),return;end
        r=real(double(c));
        if strcmp(condition,'Re(c)<0') && r>=0
            error('Cette exponentielle causale ne satisfait pas Re(c)<0 : pas de Fourier ordinaire.');
        elseif strcmp(condition,'Re(c)>0') && r<=0
            error('Cette exponentielle anticausale ne satisfait pas Re(c)>0 : pas de Fourier ordinaire.');
        end
    end

    % --------------------------------------------------------------
    % INVERSE : FRACTIONS PARTIELLES ET ROC SELON LES CORRIGES
    % --------------------------------------------------------------
    function R=solveInverse(E,info,z)
        mode=modeBox.Value;
        [b,a]=rationalCoefficients(E,mode,z);
        if strcmp(mode,'Z')
            if exist('residuez','file')~=2
                error('residuez est necessaire (Signal Processing Toolbox).');
            end
            [r,p,k]=residuez(b,a);
            domain='z';
        else
            [r,p,k]=residue(b,a);
            domain='s';
        end
        R={{'title','Etape 1 - Transformee donnee'}};
        R=add(R,'eq',['X(' domain ')=' latexCalcul(E)]);
        R=add(R,'title','Etape 2 - Decomposition en fractions partielles');
        if strcmp(mode,'Z')
            R=add(R,'eq','X(z)=K(z)+\sum_i\frac{r_i}{1-p_i z^{-1}}');
        else
            R=add(R,'eq','X(s)=K(s)+\sum_i\frac{r_i}{s-p_i}');
        end
        R=add(R,'eq',['[p_i]=' latexCalcul(sym(p(:).','r'))]);
        R=add(R,'eq',['[r_i]=' latexCalcul(sym(r(:).','r'))]);
        if any(abs(p(:)-p(:).')<1e-7 & ~eye(numel(p)),'all')
            error('Les poles multiples ne sont pas encore pris en charge.');
        end
        if strcmp(mode,'Z')
            Zdecomp=sym(0);
            for i=1:numel(p)
                Zdecomp=Zdecomp+sym(r(i),'r')/(1-sym(p(i),'r')/z);
            end
            for i=1:numel(k)
                Zdecomp=Zdecomp+sym(k(i),'r')*z^(-(i-1));
            end
        else
            Zdecomp=sym(0);
            for i=1:numel(p)
                Zdecomp=Zdecomp+sym(r(i),'r')/(s-sym(p(i),'r'));
            end
            for i=1:numel(k)
                Zdecomp=Zdecomp+sym(k(i),'r')*s^(numel(k)-i);
            end
        end
        R=add(R,'eq',['X(' domain ')=' latexCalcul(Zdecomp)]);
        [lo,hi,rocText]=readROC(info,mode,p);
        R=add(R,'title','Etape 3 - Region de convergence');
        R=add(R,'eq',mentionBornes(rocText));
        side=zeros(size(p));
        for i=1:numel(p)
            if strcmp(mode,'Z'), crit=abs(p(i));
            else, crit=real(p(i));end
            if crit<=lo+1e-7
                side(i)=1;
            elseif crit>=hi-1e-7
                side(i)=-1;
            else
                error('La ROC traverse un pole : les donnees sont incoherentes.');
            end
        end
        R=add(R,'title','Etape 4 - Paires de la table et linearite');
        terms={};
        for i=1:numel(p)
            rr=latexCalcul(sym(r(i),'r')); pp=latexCalcul(sym(p(i),'r'));
            if strcmp(mode,'Z')
                pair='\frac{1}{1-pz^{-1}}\longleftrightarrow ';
                if side(i)==1, pair=[pair 'p^n u[n]']; else, pair=[pair '-p^n u[-n-1]']; end
            else
                pair='\frac{1}{s-p}\longleftrightarrow ';
                if side(i)==1, pair=[pair 'e^{pt}u(t)']; else, pair=[pair '-e^{pt}u(-t)']; end
            end
            R=add(R,'eq',pair);
            R=add(R,'eq',['p=' pp ',\quad r=' rr]);
            if strcmp(mode,'Z')
                if side(i)==1
                    terms{end+1}=['(' rr ')(' pp ')^{n}u[n]']; %#ok<AGROW>
                    R=add(R,'eq',terms{end});
                else
                    terms{end+1}=['-(' rr ')(' pp ')^{n}u[-n-1]']; %#ok<AGROW>
                    R=add(R,'eq',terms{end});
                end
            else
                if side(i)==1
                    terms{end+1}=['(' rr ')e^{(' pp ')t}u(t)']; %#ok<AGROW>
                    R=add(R,'eq',terms{end});
                else
                    terms{end+1}=['-(' rr ')e^{(' pp ')t}u(-t)']; %#ok<AGROW>
                    R=add(R,'eq',terms{end});
                end
            end
        end
        if strcmp(mode,'Z')
            for i=1:numel(k)
                terms{end+1}=['(' latexCalcul(sym(k(i),'r')) ')\delta[n-' num2str(i-1) ']']; %#ok<AGROW>
            end
            name='x[n]';
        else
            if numel(k)>1
                error('Les derivees de Dirac en Laplace ne sont pas encore gerees.');
            end
            if numel(k)==1
                terms{end+1}=['(' latexCalcul(sym(k(1),'r')) ')\delta(t)']; %#ok<AGROW>
            end
            name='x(t)';
        end
        R=add(R,'title','Resultat final');
        if isempty(terms), rhs='0'; else,rhs=strjoin(terms,'+');end
        R=add(R,'eq',[name '=' rhs]);
        if drawBox.Value
            drawInverse(r,p,k,side,mode);
            if ~isempty(rocTab), drawROC(p,lo,hi,mode); end
        end
    end
    function [b,a]=rationalCoefficients(E,mode,z)
        if strcmp(mode,'Z')
            q=sym('q');
            Et=simplify(subs(E,z,1/q));
            [num,den]=numden(Et);
            try
                b=fliplr(sym2poly(expand(num)));
                a=fliplr(sym2poly(expand(den)));
            catch
                error('Inverse Z : entrer une fraction rationnelle a coefficients numeriques en z^(-1).');
            end
        else
            [num,den]=numden(E);
            try
                b=sym2poly(expand(num));
                a=sym2poly(expand(den));
            catch
                error('Inverse Laplace : entrer une fraction rationnelle a coefficients numeriques en s.');
            end
        end
        if isempty(a)||a(1)==0 || any(~isfinite([b a]))
            error('Numerateur / denominateur non valides.');
        end
    end
    function [lo,hi,label]=readROC(info,mode,p)
        if ~isempty(info.low), lo=evalScalar(info.low);
        else,lo=-inf;end
        if ~isempty(info.high),hi=evalScalar(info.high);
        else,hi=inf;end
        support=lower(regexprep(info.support,'\s+',''));
        if strcmp(mode,'Z')
            if isempty(info.low)&&isempty(info.high)
                if ismember(support,{'n>=0','causal','causale'})
                    lo=max(abs(p));hi=inf;
                elseif ismember(support,{'n<=-1','anticausal','anticausale'})
                    lo=0;hi=min(abs(p));
                elseif isempty(p)
                    lo=0;hi=inf;
                else
                    error(['L''inverse Z bilaterale n''est pas unique sans ROC ou support. ', ...
                        'Ajouter ; rocMin=..., ; rocMax=... ou ; support=... dans la saisie.']);
                end
            elseif isempty(info.low),lo=0;end
            if lo<0 || hi<=lo, error('Bornes de ROC Z invalides.');end
            if isinf(hi)
                label=['|z|>' latexCalcul(sym(lo,'r'))];
            elseif lo==0
                label=['|z|<' latexCalcul(sym(hi,'r'))];
            else
                label=[latexCalcul(sym(lo,'r')) '<|z|<' latexCalcul(sym(hi,'r'))];
            end
        else
            if isempty(info.low)&&isempty(info.high)
                if ismember(support,{'t>=0','causal','causale'})
                    lo=max(real(p));hi=inf;
                elseif ismember(support,{'t<=0','anticausal','anticausale'})
                    lo=-inf;hi=min(real(p));
                elseif isempty(p)
                    lo=-inf;hi=inf;
                else
                    error('Inverse Laplace bilaterale : il faut une ROC ou un support indique dans l''enonce.');
                end
            end
            if hi<=lo,error('Bornes de ROC invalides.');end
            shownLo=sym(lo,'r'); shownHi=sym(hi,'r');
            if ~isempty(info.low), shownLo=expressionRationnelleZ(info.low); end
            if ~isempty(info.high), shownHi=expressionRationnelleZ(info.high); end
            if isinf(lo) && isinf(hi), label='\forall s';
            elseif isinf(lo), label=['\operatorname{Re}(s)<' latexCalcul(shownHi)];
            elseif isinf(hi), label=['\operatorname{Re}(s)>' latexCalcul(shownLo)];
            else, label=[latexCalcul(shownLo) '<\operatorname{Re}(s)<' latexCalcul(shownHi)]; end
        end
    end
    function nval=evalScalar(raw)
        nval=double(expressionRationnelleZ(raw));
        if ~isscalar(nval)||~isreal(nval)||isnan(nval)
            error('Borne numerique attendue, par exemple sqrt(2)/2 ou 1.5.');
        end
    end
    function label=mentionBornes(label)
        if contains(label,'\appDecimal')
            label=[label '\quad(\mathrm{bornes\ arrondies})'];
        end
    end
    function drawDirectSignal(E,info,v)
        cla(graphAx);
        try
            if char(v)=='n'
                xv=-12:22;
            else
                xv=linspace(-5,5,700);
            end
            if ~isempty(info.plotRange)
                range=split(string(info.plotRange),',');
                if numel(range)~=2,error('Intervalle : ex. -5,5');end
                low=evalScalar(char(range(1))); high=evalScalar(char(range(2)));
                if char(v)=='n',xv=ceil(low):floor(high);
                else,xv=linspace(low,high,700);end
            end
            sup=normalizeSupport(info.support,v,E);
            [base,~]=removeStep(E,v,sup);
            f=matlabFunction(base,'Vars',v);
            y=f(xv);
            if isscalar(y),y=y+zeros(size(xv));end
            if strcmp(sup,'t>=0')||strcmp(sup,'n>=0'),y(xv<0)=0;end
            if strcmp(sup,'t<=0'),y(xv>0)=0;end
            if strcmp(sup,'n<=-1'),y(xv>=0)=0;end
            if char(v)=='n',stem(graphAx,xv,real(y),'filled');
            else,plot(graphAx,xv,real(y),'LineWidth',1.5);end
            grid(graphAx,'on');
            xlabel(graphAx,char(v)); ylabel(graphAx,['x(' char(v) ')']);
            title(graphAx,'Signal - partie reelle');
        catch
            title(graphAx,'Tracer impossible : parametre symbolique ou expression non prise en charge');
        end
    end
    function drawInverse(r,p,k,side,mode)
        cla(graphAx);
        if strcmp(mode,'Z')
            v=-15:15; y=zeros(size(v));
            for ii=1:numel(p)
                if side(ii)==1,sel=v>=0;y(sel)=y(sel)+r(ii)*p(ii).^v(sel);
                else,sel=v<=-1;y(sel)=y(sel)-r(ii)*p(ii).^v(sel);end
            end
            for ii=1:numel(k)
                y(v==(ii-1))=y(v==(ii-1))+k(ii);
            end
            stem(graphAx,v,real(y),'filled');xlabel(graphAx,'n');ylabel(graphAx,'x[n]');
        else
            v=linspace(-5,5,501);y=zeros(size(v));
            for ii=1:numel(p)
                if side(ii)==1,sel=v>=0;y(sel)=y(sel)+r(ii)*exp(p(ii)*v(sel));
                else,sel=v<0;y(sel)=y(sel)-r(ii)*exp(p(ii)*v(sel));end
            end
            plot(graphAx,v,real(y),'LineWidth',1.5);
            xlabel(graphAx,'t');ylabel(graphAx,'x(t)');
        end
        grid(graphAx,'on');title(graphAx,'Transformee inverse - signal');
    end
    function drawROC(p,lo,hi,mode)
        cla(rocAx);hold(rocAx,'on');
        if strcmp(mode,'Z')
            th=linspace(0,2*pi,400);
            if isfinite(lo),plot(rocAx,lo*cos(th),lo*sin(th),'--');end
            if isfinite(hi),plot(rocAx,hi*cos(th),hi*sin(th),'--');end
            xlabel(rocAx,'Re(z)');ylabel(rocAx,'Im(z)');
        else
            if isfinite(lo),xline(rocAx,lo,'--');end
            if isfinite(hi),xline(rocAx,hi,'--');end
            xlabel(rocAx,'Re(s)');ylabel(rocAx,'Im(s)');
        end
        plot(rocAx,real(p),imag(p),'rx','MarkerSize',11,'LineWidth',2);
        grid(rocAx,'on');axis(rocAx,'equal');hold(rocAx,'off');
        title(rocAx,'Poles et frontieres de ROC (sans ombrage)');
    end
end

function finishSolve(button,status,ink)
if isvalid(button), button.Enable='on'; end
if isvalid(status) && strcmp(status.Text,'Calcul en cours…')
    status.Text='Résultat';
    status.FontColor=ink;
end
end
