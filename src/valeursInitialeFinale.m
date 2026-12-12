function S=valeursInitialeFinale(input,notion,initiale,finale)
% Appliquer les théorèmes aux branches causales certifiées.
assert(initiale || finale,'Cocher Valeur initiale ou Valeur finale.');
[parts,info,v,cleanup]=donneesOperationTransformee(input,notion);
assert(numel(parts)==1 && ~isempty(parts{1}),'Saisir une transformée scalaire.');
letter=char(v); discrete=strcmp(letter,'z');
parsed=regexp(parts{1},['^([A-Za-z])\s*\(\s*' letter '\s*\)\s*=\s*(.+)$'],'tokens','once');
name='X'; raw=parts{1};
if ~isempty(parsed), name=upper(parsed{1}); raw=parsed{2}; end
F=expressionRationnelleZ(raw);
time='t'; if discrete, time='n'; end
assert(isscalar(F) && ~has(F,sym(time)),'Saisir une transformée scalaire en %s.',letter);
F=simplifyFraction(F);
R=racinesLaplace(F,v,false,true);
assert(R.rational,'Les conditions des théorèmes sont vérifiées ici pour les transformées rationnelles.');
conditional=isempty(info.support) && isempty(info.low) && isempty(info.high);
causalInfo=info;
if isempty(info.support) && ~(discrete && R.improper), causalInfo.support='causal'; end
B=regionsOperationTransformee(R,v,causalInfo);
if isempty(B) && ~strcmp(causalInfo.support,info.support)
    B=regionsOperationTransformee(R,v,info);
end
assert(~isempty(B),'Aucune région de convergence compatible avec les données.');
S=struct('initiale',sym([]),'finale',sym([]),'rows',{{}},'answers',{{}},'copy','');
freq=[name '(' letter ')']; x=lower(name);
if discrete
    first=[x '[0]']; last=[x '[\infty]'];
    firstFactor=sym(1); lastFactor=1-1/v; lastPoint=sym(1);
    firstRule=['\lim_{z\to\infty}' freq];
    lastRule=['\lim_{z\to1}(1-z^{-1})' freq];
    criterion='|p|<1';
    product=['(1-z^{-1})' freq];
else
    first=[x '(0^+)']; last=[x '(\infty)'];
    firstFactor=v; lastFactor=v; lastPoint=sym(0);
    firstRule=['\lim_{s\to+\infty}s' freq];
    lastRule=['\lim_{s\to0}s' freq];
    criterion='\Re(p)<0';
    product=['s' freq];
end
for condition=info.symbolicConditions
    S.rows{end+1}={'eq',latexCalcul(condition)};
end
S.rows{end+1}={'eq',[freq '=' latexCalcul(F)]};
copies={};
scaled=sym([]);
if ~any(strcmp({B.causality},'causal'))
    message='Les théorèmes demandés exigent un signal causal. Aucune branche causale ne correspond aux données.';
    S.rows{end+1}={'text',message}; S.answers={['\text{' message '}']};
    return
end
if conditional || numel(B)>1
    S.rows{end+1}={'text','Les valeurs ci-dessous concernent la branche causale.'};
    S.answers{end+1}='\text{Branche causale}';
end
causal=B(find(strcmp({B.causality},'causal'),1));
S.rows{end+1}={'eq',['\mathrm{RdC}\quad ' causal.displayLabel]};
if initiale
    if discrete || R.strictlyProper
        S.initiale=evaluer(first,firstRule,firstFactor,inf,'initiale');
    else
        raison('initiale','la partie polynomiale produit une impulsion ou ses dérivées à l’origine');
    end
end
if finale
    removed=isAlways(R.poles==lastPoint,'Unknown','false') & R.multiplicity==1;
    poles=R.poles(~removed);
    if discrete, admissible=abs(poles)<1; else, admissible=real(poles)<0; end
    S.rows{end+1}={'eq',[criterion '\quad\text{pour chaque pôle de }' product]};
    if ~isempty(poles)
        S.rows{end+1}={'eq',['p\in ' latexCalcul(poles)]};
    end
    if any(isAlways(~admissible,'Unknown','false'))
        raison('finale','un pôle du produit réduit enfreint la condition du théorème');
    elseif ~all(isAlways(admissible,'Unknown','false'))
        raison('finale','les conditions fournies ne certifient pas la position de tous les pôles');
    else
        S.finale=evaluer(last,lastRule,lastFactor,lastPoint,'finale');
    end
end
S.copy=strjoin(copies,newline);

    function value=evaluer(label,rule,factor,point,kind)
        if isequal(factor,sym(1))
            E=F;
        else
            if isempty(scaled), scaled=simplifyFraction(factor*F); end
            E=scaled;
        end
        if isequal(point,inf)
            value=limit(E,v,inf);
            endpoint='+\infty'; if discrete, endpoint='\infty'; end
        else
            value=subs(E,v,point);
            endpoint=char(point);
        end
        if isempty(symvar(value))
            finite=isfinite(double(value));
        else
            finite=isempty(regexpi(char(value),'\<(?:limit|inf|infinity|nan|undefined)\>','once'));
        end
        if ~finite
            raison(kind,'la limite finie ne peut pas être certifiée');
            value=sym([]);
            return
        end
        [~,denominator]=numden(value);
        if ~isempty(symvar(denominator)) && ~isAlways(denominator~=0,'Unknown','false')
            S.rows{end+1}={'eq',[latexCalcul(denominator) '\ne0\quad\text{pour la valeur ' kind '}']};
        end
        answer=[label '=' latexCalcul(value)];
        S.rows{end+1}={'eq',[label '=' rule '=\lim_{' letter '\to' endpoint '}\left(' latexCalcul(E) '\right)=' latexCalcul(value)]};
        S.answers{end+1}=answer;
        plainLabel=strrep(label,'\infty','inf');
        copies{end+1}=[plainLabel '=' char(value)];
    end

    function raison(kind,message)
        text=['Valeur ' kind ' indisponible : ' message '.'];
        S.rows{end+1}={'text',text}; S.answers{end+1}=['\text{' text '}'];
    end
end
