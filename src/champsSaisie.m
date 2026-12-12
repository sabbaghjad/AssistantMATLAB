function F=champsSaisie(notion,operation,calcul)
% Description des contrôles, indépendante des moteurs symboliques.
F=struct('key',{},'label',{},'kind',{},'advanced',{},'hint',{});
if strcmp(operation,'Schéma fonctionnel'), return; end
z=strcmp(notion,'Z'); fourier=strcmp(notion,'Fourier');
inverse=strcmp(operation,'Inverse'); direct=strcmp(operation,'Directe');
frequence=strcmp(operation,'Réponse fréquentielle');
notch=z && frequence && strcmp(calcul,'coupeBande');
response=ismember(operation,{'Réponse à une entrée','Réponse à l’échelon'});
difference=strcmp(operation,'Équation aux différences');
edo=strcmp(operation,'Équation différentielle');
if ~fourier && inverse && strcmp(calcul,'polesZeros')
    if z, examplePoles='0,0 ou 2+2i,2-2i'; else, examplePoles='-1,-2+3i,-2-3i'; end
    add('poles','Pôles (liste)','text',false,examplePoles);
    add('zeros','Zéros (liste)','text',false,'1i,-1i');
    add('gain','Gain G (vide = symbolique)','text',false,'G');
    add('support','Support','support',false,'');
    add('stabilite','Stabilité','stability',false,'');
    if z, analysisLabel='RdC, stabilité, support et FIR/IIR'; else, analysisLabel='RdC, causalité et stabilité'; end
    add('result_analyse',analysisLabel,'check',false,'');
    add('result_transfert','Fonction de transfert','check',false,'');
    add('result_carte','Diagramme pôles-zéros','check',false,'');
    add('result_frequence','Réponse fréquentielle (module et phase)','check',false,'');
    add('result_impulsion','Réponse impulsionnelle','check',false,'');
    if z, add('result_difference','Équation aux différences','check',false,''); end
    add('rocMin','RdC minimale','text',true,'');
    add('rocMax','RdC maximale','text',true,'');
    if z
        add('Fe','Fréquence d’échantillonnage (Hz)','text',true,'120');
        add('points','Points (rad/éch. ou Hz avec Fe)','text',true,'0,pi/2,pi');
        add('condition','Condition sur les paramètres','text',true,'abs(a)<1');
    else
        add('points','Pulsations (rad/s)','text',true,'1,10,100');
        parametres(true);
    end
    return
end
if fourier
    if direct
        add('reference','Signal / spectre de référence','text',false,'X(omega)=… ou x(t)=…');
        add('affine','Transformation a·x(b·t+c)','affine',false,'a, b, c');
        add('T','Période T (s)','text',false,'11');
        add('nb','Nombre de périodes affichées','text',true,'3');
        add('n','Indices des copies','text',true,'-1,0,1');
        add('intervalle','Intervalle temporel (s)','text',true,'-5,5');
    elseif strcmp(operation,'Énergie') && strcmp(calcul,'bande')
        add('bandes','Bandes (rad/s)','text',false,'0,2*sqrt(3) | 5,8');
        add('miroir','Ajouter les bandes négatives','mirror',false,'');
        add('facteur','Facteur multiplicatif','text',true,'1');
    elseif strcmp(operation,'Échantillonnage')
        add('omegae','Pulsation d’échantillonnage (rad/s)','text',false,'4*omega0');
    elseif strcmp(operation,'Comparer les spectres')
        add('spectres','Autres spectres (un par ligne)','multi',false,'Y(w)=cos(w)');
        add('we','Pulsation de comparaison (rad/s)','text',true,'4*omega0');
    elseif frequence
        add('entree','Entrée facultative x(t) ou X(omega)','entreeFourier',false,'x(t)=sinc(t)/pi');
        parametres(true);
        add('intervalle','Intervalle (rad/s)','text',true,'-10,10');
    end
    return
end
if z && frequence && strcmp(calcul,'correction')
    add('Fe','Fréquence d’échantillonnage (Hz)','text',false,'480');
    add('objectif','Objectif de la correction','objectif',false,'');
    add('correcteur','Forme du correcteur','text',false,'1-z0*z^-1');
    add('egalisation','Condition de correction','egalisation',false,'');
    add('f1','Première fréquence (Hz)','text',false,'0');
    add('f2','Deuxième fréquence (Hz)','text',false,'240');
    return
end
if notch
    add('Fe','Fréquence d’échantillonnage (Hz)','text',false,'480');
    add('f0','Fréquence à supprimer (Hz)','text',false,'60');
    add('G','Gain G','text',false,'1');
    add('points','Fréquences à évaluer (Hz)','text',true,'0,60,240');
    add('intervalle','Intervalle (Hz)','text',true,'0,240');
    return
end
if strcmp(operation,'Fonction de transfert')
    if z, v='z'; else, v='s'; end
    if strcmp(calcul,'entree'), second='H'; else, second='X'; end
    if ~strcmp(calcul,'inverse')
        operand=[second '(' v ')'];
        add('entree',operand,'transforme',false,[operand '=1']);
    end
    convergence(true,true);
    F(strcmp({F.key},'support')).label='Support du résultat';
    F(strcmp({F.key},'stabilite')).label='Stabilité BIBO du résultat';
    if ismember(calcul,{'entree','sortie'}), F(strcmp({F.key},'stabilite'))=[]; end
    parametres(true);
    return
end
if strcmp(operation,'Valeurs initiale et finale')
    add('result_initiale','Valeur initiale','check',false,'');
    add('result_finale','Valeur finale','check',false,'');
    convergence(true,false);
    parametres(true);
    return
end
if strcmp(operation,'Réalisation de filtre')
    return
end
if strcmp(operation,'Réponse à une entrée')
    add('entree','Entrée x(t) ou X(s)','text',false,'x(t)=u(t)');
end
if difference
    if ~strcmp(calcul,'excitation')
        if ~strcmp(calcul,'entree'), add('entree','Entrée imposée x[n]','text',false,'delta[n]'); end
        if ~strcmp(calcul,'conversion'), add('sortie','Sortie imposée y[n]','text',false,'(1/2)^n*u[n]'); end
        if ~strcmp(calcul,'conditions'), add('repos','Repos initial','check',false,''); end
        add('passeX','Valeurs passées de x','multi',true,'x[-1]=0');
    end
    if ~strcmp(calcul,'conditions'), add('passeY','Conditions initiales de y','multi',false,'y[-1]=0'); end
elseif edo
    add('initiales','Conditions initiales (une par ligne)','multi',false,"y(0)=1, puis y'(0)=0 sur une autre ligne");
elseif direct || inverse || response || frequence
    convergence(~direct,response);
    if strcmp(operation,'Réponse à une entrée')
        add('supportX','Support de X(s)','support',true,'');
        add('rocMinX','rocMinX : borne gauche Re(s)','text',true,'0');
        add('rocMaxX','rocMaxX : borne droite Re(s)','text',true,'1');
    end
end
if frequence
    if z, add('Fe','Fréquence d’échantillonnage (Hz)','text',false,'120'); end
    if z, add('points','Points (rad/éch. ou Hz avec Fe)','text',false,'0,pi/2,pi');
    else, add('points','Pulsations (rad/s)','text',false,'1,10,100'); end
    add('formelle','Calcul hors RdC (formelle)','check',true,'');
    add('intervalle','Intervalle fréquentiel (mêmes unités)','text',true,'0.1,100');
else
    if z, unit='indices n'; else, unit='temps (s)'; end
    add('intervalle',['Intervalle de tracé · ' unit],'text',true,'0,12');
end
parametres(~difference);
    function add(key,label,kind,advanced,hint)
        F(end+1)=struct('key',key,'label',label,'kind',kind,'advanced',advanced,'hint',char(hint));
    end
    function parametres(conditions)
        if conditions, add('condition','Conditions sur les paramètres','multi',true,'a>0'); end
    end
    function convergence(bornes,stable)
        add('support','Support du système / signal','support',false,'');
        if stable, add('stabilite','Stabilité BIBO du système','stability',false,''); end
        if bornes
            if z, labels={'rocMin : rayon intérieur |z|','rocMax : rayon extérieur |z|'}; else, labels={'rocMin : borne gauche Re(s)','rocMax : borne droite Re(s)'}; end
            add('rocMin',labels{1},'text',true,'');
            add('rocMax',labels{2},'text',true,'');
        end
    end
end
