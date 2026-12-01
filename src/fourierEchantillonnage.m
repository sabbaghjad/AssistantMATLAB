function [rows,curves,answers,copyText]=fourierEchantillonnage(raw,operation,known,draw)
% sinc(v)=sin(v)/v. r désigne le rapport omega_e/omega_0.
if nargin<3, known={}; end
if nargin<4, draw=true; end
source=regexprep(char(raw),'\s+','');
temporalAssignment=startsWith(source,'x(t)=');
source=regexprep(source,'^x\(t\)=','');
parts=split(string(source),';');
rate='';
if strcmp(operation,'Échantillonnage')
    signal=char(parts(1));
    expression=regexprep(signal,'^[A-Za-z]\w*\((?:w|omega)\)=','');
    if ~isempty(regexp(expression,'\<(?:w|omega)=0\>','once'))
        error('Pour la pulsation ω₀, écris omega0 sans signe égal. Exemple : omega0*sinc(omega0*t)^2; omegae=4*omega0.');
    end
    if contains(expression,'=')
        error('Vérifie le signe égal dans le signal. Exemple : omega0*sinc(omega0*t)^2.');
    end
    % Accepter les produits implicites des expressions manuscrites, ex. 4cos(20t).
    expression=regexprep(expression,'(\d)((?:cos|sin|exp|sinc)\()','$1*$2');
    expression=regexprep(expression,'(?<![\w.])((?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?)t\>','$1*t');
    temporal=temporalAssignment || ~isempty(regexp(expression,'\<t\>','once'));
    spectral=~isempty(regexp(signal,'\<(w|omega)\>','once'));
    if temporal && spectral
        error('Utilise t pour le temps et omega0 pour la pulsation du signal. Exemple : omega0*sinc(omega0*t)^2.');
    end
    if numel(parts)>1
        if numel(parts)~=2 || ~startsWith(parts(2),'omegae=') || strlength(parts(2))<=7
            error('L’option facultative s’écrit ; omegae=8 ou ; omegae=4*omega0.');
        end
        rate=extractAfter(parts(2),'omegae=');
        parts=parts(1);
    end
    if spectral || (~temporal && ~isempty(rate))
        [rows,curves,answers,copyText]=echantillonnerSpectre(expression,rate,known,draw);
        return
    end
    if temporal && ~startsWith(expression,'repliques(')
        parts(1)=string(expression);
        cardinal=paireCardinale(expression,known);
        if isempty(cardinal)
            t=sym('t','real'); w=sym('omega','real');
            x=expressionSpectrale(expression,t,known,'t');
            X=fourier(x,t,w);
            if ~isempty(regexpi(char(X),'\<fourier\s*\(','once'))
                error('Transformée directe indisponible pour ce signal. Saisir son spectre sous la forme X(omega)=... .');
            end
            [sampleRows,curves,answers,copyText]=echantillonnerSpectre(char(X),rate,known,draw);
            rows=[etapeCalcul('Transformée de Fourier',{},{['x(t)=' latexCalcul(x)]}, ...
                {['X(\omega)=' latexCalcul(X)]}) sampleRows];
            return
        elseif ~isempty(rate) || ~cardinal.squared
            [sampleRows,curves,answers,copyText]=echantillonnerSpectre(cardinal.spectrum,rate,known,draw);
            rows=[cardinal.rows sampleRows];
            return
        end
    end
end

replica=regexp(char(parts(1)),'^repliques\((.*),([^,]+)\)$','tokens','once');
if ~isempty(replica), parts(1)=string(replica{1}); end
triangle=regexp(char(parts(1)),'^(?:X\(w\)=)?(.+)\*trian\(w,([^,]+)\)$','tokens','once');
cardinal=paireCardinale(parts(1),known);
if (isempty(cardinal) && isempty(triangle)) || numel(parts)>1
    error('Saisir sinc(t) ou omega0*sinc(omega0*t)^2. Pour l’échantillonnage, on peut aussi saisir un signal x(t) ou un spectre X(omega).');
end
if isempty(triangle)
    A=cardinal.A;
    B=cardinal.B;
    squared=cardinal.squared;
else
    B=simplify(expressionRationnelleZ(triangle{2})/4);
    A=simplify(expressionRationnelleZ(triangle{1})*B/sym(pi));
    squared=true;
end
if isAlways(B<=0,'Unknown','false') || isAlways(A==0,'Unknown','false')
    error('Le signal étudié doit avoir une échelle strictement positive et une amplitude non nulle.');
end
if ~squared && ~strcmp(operation,'Énergie par Parseval')
    error('Pour cette opération, saisir un sinus cardinal au carré.');
end
notation=@(value) strtrim(strrep(latexCalcul(value),'\omega _{0}','\omega_0'));
b=notation(B);
peak=notation(simplify(A*sym(pi)/B));
symbol='E_x';
width=@(factor) notation(factor*B);
shape=['\Pi_{' width(2) '}'];
if squared
    shape=['\Lambda_{' width(4) '}'];
end
X=[peak '\,' shape '(\omega)'];
rows=etapeCalcul('Sinc',{paireFourier('Sinc')}, ...
    {['\omega_b=2B,\quad B=' b ',\quad A=' notation(A)]}, ...
    {['\mathrm{sinc}(' b 't)\longleftrightarrow\frac{\pi}{' b '}\Pi_{' width(2) '}(\omega)']});
if squared
    rows=[rows etapeCalcul('Multiplication',{paireFourier('Multiplication')},{}, ...
        {'p^2(t)\longleftrightarrow\frac{1}{2\pi}(P\circledast P)(\omega)'})];
end
rows{end+1}={'eq',['X(\omega)=' X]};
if ~isempty(cardinal), rows=cardinal.rows; end
answers={};
copyText='';
curves=struct('w',{},'y',{},'title',{});
if strcmp(operation,'Énergie par Parseval')
    if numel(parts)>1, error('Saisir uniquement le signal pour cette opération.'); end
    rows(end+1:end+3)={{'title','Relation de Parseval'}, ...
        {'eq',paireFourier('Relation de Parseval')}, ...
        {'eq',[symbol '=\frac{1}{2\pi}\int_{-\infty}^{\infty}\left|' X '\right|^2\,d\omega<\infty']}};
    answers={rows{end}{2}};
    if squared, copyText=['X(w)=' char(simplify(A*sym(pi)/B)) '*trian(w,' char(4*B) ')']; end
    return
end
rows(end+1:end+8)={{'title','Train d’impulsion'},{'eq',paireFourier('Train d’impulsion')}, ...
    {'eq','x_e(t)=x(t)\sum_k\delta(t-kT_e)'}, ...
    {'eq','T_e=\frac{1}{F_e},\quad\omega_e=\frac{2\pi}{T_e}'}, ...
    {'eq','\sum_{k=-\infty}^{\infty}\delta(t-kT_e)\ \longleftrightarrow\ \frac{2\pi}{T_e}\sum_{k=-\infty}^{\infty}\delta(\omega-k\omega_e)'}, ...
    {'title','Multiplication'},{'eq',paireFourier('Multiplication')},{'eq','X_e(\omega)=\frac{1}{T_e}\sum_{k=-\infty}^{\infty}X(\omega-k\omega_e)'}};
sampled=['\frac{' peak '}{T_e}\sum_{k=-\infty}^{\infty}' shape '\left(\omega-k\frac{2\pi}{T_e}\right)'];
rows{end+1}={'eq',['X_e(\omega)=' sampled]};
if strcmp(operation,'Échantillonnage') && numel(parts)==1 && isempty(replica)
    answers={rows{end}{2}};
    spectrum=[char(simplify(A*sym(pi)/B)) '*trian(w,' char(4*B) ')'];
    copyText=['repliques(' spectrum ',we)'];
    if draw
        [preview,curves]=echantillonnerSpectre(spectrum,'',{},true);
        notes=cellfun(@(row) strcmp(row{1},'text'),preview);
        rows=[rows preview(notes)];
    end
    return
end
if strcmp(operation,'Restitution'), ratios=[4 2]; else, ratios=[4 1 2]; end
if ~isempty(replica)
    rate=regexprep(replica{2},'(\d)(wo|w0|omega0)\>','$1*$2');
    rate=expressionRationnelleZ(rate);
    rate=subs(rate,[sym('wo') sym('w0') sym('omega0')],[B B B]);
    relative=simplify(rate/B);
    if ~isempty(symvar(relative))
        error('Remplacer we par une valeur comme 4*wo ou 4wo dans le spectre copié.');
    end
    ratios=double(relative);
end
if any(~isfinite(ratios) | ratios<=0) || ~isreal(ratios) || numel(ratios)>4
    error('Saisir de un à quatre rapports positifs et finis.');
end
reconstruct=strcmp(operation,'Restitution');
if reconstruct
    rows(end+1:end+2)={{'title','3. Garder la bande du filtre'}, ...
        {'eq','X_r(\omega)=X_e(\omega)H(\omega)=X_e(\omega)\Pi_{\omega_e}(\omega)'}};
else
    rows(end+1:end+2)={{'title','3. Tracer les copies et leur somme'}, ...
        {'eq',['\omega_k=k\omega_e,\quad |\omega-\omega_k|\leq ' width(2)]}};
end
for ratio=ratios
    n=texteCalcul(sym(ratio,'r'));
    rows{end+1}={'title',['Rapport ' n]};
    samplingRate=notation(sym(ratio)*B);
    rows{end+1}={'eq',['\omega_e=' samplingRate ',\quad\omega_k=k\left(' samplingRate '\right)']};
    if ratio>=4
        comment='Les triangles se touchent ou sont séparés.';
        if reconstruct, comment=[comment ' Le filtre isole le triangle central.']; end
    else
        comment='Les copies se recouvrent. Le repliement modifie le spectre et empêche de retrouver le signal original.';
    end
    rows{end+1}={'text',comment};
    if reconstruct
        if ratio>=4
            rows{end+1}={'eq',['X_r(\omega)=\frac{' peak '}{T_e}' shape '(\omega)']};
            rows{end+1}={'eq',['x_r(t)=\frac{1}{T_e}\,' notation(A) '\operatorname{sinc}^{2}(' b 't)']};
            rows{end+1}={'text','Le signal d’origine est restitué à un facteur 1/Te près.'};
        elseif ismember(ratio,[1 2])
            height=latexCalcul(simplify((2*A*sym(pi)/B)/sym(ratio)));
            cutoff=notation(sym(ratio)*B/2);
            rows{end+1}={'text','Dans la bande du filtre, la somme des copies est constante. On obtient une porte. La paire porte–sinc donne le signal restitué.'};
            rows{end+1}={'eq',['X_r(\omega)=\frac{' height '}{T_e}\Pi_{\omega_e}(\omega)']};
            rows{end+1}={'eq',['x_r(t)=\frac{' notation(A) '}{T_e}\operatorname{sinc}\left(' cutoff 't\right)']};
        else
            rows{end+1}={'eq','x_r(t)=\frac{1}{2\pi}\int_{-\frac{\omega_e}{2}}^{\frac{\omega_e}{2}}X_e(\omega)e^{j\omega t}\,d\omega'};
        end
        idx=find(cellfun(@(row) strcmp(row{1},'eq') && startsWith(row{2},'x_r(t)='),rows),1,'last');
        answers{end+1}=[rows{idx}{2} ',\qquad \omega_e=' samplingRate]; %#ok<AGROW>
    elseif ismember(ratio,[1 2])
        height=latexCalcul(simplify((2*A*sym(pi)/B)/sym(ratio)));
        rows{end+1}={'eq',['X_e(\omega)=\frac{' height '}{T_e}']};
    end
    w=linspace(-3,3,1801)*ratio;
    if reconstruct, w=sort(unique([w -ratio/2 ratio/2])); end
    phase=mod(w,ratio); distances=[phase; ratio-phase];
    count=max(0,1+floor((2-distances)/ratio));
    values=sum(count.*(1-distances/2)-ratio/4.*count.*(count-1),1);
    label=['X_e, rapport ' n];
    if reconstruct
        values(abs(w)>ratio/2)=0;
        label=['X_r, rapport ' n];
    end
    curves(end+1)=struct('w',w,'y',values,'title',label); %#ok<AGROW>
end
if ~reconstruct
    rows{end+1}={'text','Voir les courbes dans l’onglet Spectre de Fourier. Les axes sont normalisés par ω0 et par la hauteur d’une copie.'};
end
end
