function [signals,steps,algebra,modes]=inverseLaplace(N,D,s,t,rootsInfo,regions,name)
% Décomposer la fraction une fois, puis appliquer les paires à chaque RdC.
[quotient,remainder]=quorem(N,D,s);
[impulses,impulseRows,terms]=partiePolynomiale(quotient,s,t);
algebra={};
if ~isequal(quotient,sym(0)) && ~isequal(D,sym(1))
    algebra=etapeCalcul('Division polynomiale',{[name '(s)=Q(s) +\frac{R(s)}{D(s)}']}, ...
        {['Q(s)=' latexCalcul(quotient)],['R(s)=' latexCalcul(remainder)]},{});
end

poles=rootsInfo.poles;
impulseCount=numel(terms);
coefficients=sym([]); termPoles=sym([]); orders=[];
for j=1:numel(poles)
    p=poles(j); m=rootsInfo.multiplicity(j);
    if m==1
        regular=remainder/diff(D,s);
    else
        reduced=quorem(D,(s-p)^m,s);
        regular=remainder/reduced;
    end
    for k=m:-1:1
        c=simplify(subs(diff(regular,s,m-k),s,p)/factorial(sym(m-k)));
        if isAlways(c==0,'Unknown','false'), continue; end
        coefficients(end+1)=c; termPoles(end+1)=p; orders(end+1)=k; %#ok<AGROW>
        terms{end+1}=c/(s-p)^k; %#ok<AGROW>
    end
end
if ~isempty(poles)
    [parts,rounded]=cellfun(@latexCalcul,terms,'UniformOutput',false);
    frequencyText=parts(impulseCount+1:end);
    total=strrep(strjoin(parts,'+'),'+-','-');
    relation='='; if any([rounded{:}]), relation='\approx '; end
    algebra=[algebra etapeCalcul('Décomposition en fractions partielles',{}, {}, ...
        {[name '(s)' relation total]})];
end

conjugates=pairesConjuguees(termPoles,coefficients,orders);
% Un terme garde la même paire et la même démarche pour un côté donné.
termCache=cell(numel(coefficients),2);
signals=sym(zeros(1,size(regions,1)));
steps=cell(size(signals));
if nargout>3, modes=cell(size(signals)); end
for branch=1:size(regions,1)
    x=impulses;
    rows=impulseRows;
    combined={};
    branchModes=struct('pole',{},'order',{},'expression',{});
    for j=1:numel(coefficients)
        p=termPoles(j); c=coefficients(j); k=orders(j);
        lo=regions(branch,1); hi=regions(branch,2);
        right=isAlways(real(p)<=lo,'Unknown','false');
        assert(right || isAlways(real(p)>=hi,'Unknown','false'), ...
            'La RdC ne peut contenir de pôle. Préciser l’ordre des bornes et des pôles.');
        side=1+right;
        if isempty(termCache{j,side})
            [y,pairRows]=inverserTerme(p,c,k,right,s,t,frequencyText{j});
            termCache{j,side}={y,pairRows};
        else
            [y,pairRows]=deal(termCache{j,side}{:});
        end
        rows=[rows pairRows]; %#ok<AGROW>
        partner=conjugates(j);
        if partner~=0 && j>partner, continue; end
        if partner~=0
            oscillation=real(c)*cos(imag(p)*t)-imag(c)*sin(imag(p)*t);
            envelope=2*t^(k-1)*exp(real(p)*t)/factorial(sym(k-1));
            realTerm=simplify(envelope*oscillation);
            if right, realTerm=realTerm*heaviside(t); else, realTerm=-realTerm*heaviside(-t); end
            y=realTerm;
            combined{end+1}=['p=' notationCours(latexCalcul(p)) ',\quad \bar p=' ...
                notationCours(latexCalcul(conj(p))) '\quad\Rightarrow\quad ' notationCours(latexCalcul(realTerm))]; %#ok<AGROW>
        end
        x=x+y;
        if nargout>3
            branchModes(end+1)=struct('pole',p,'order',k,'expression',y); %#ok<AGROW>
        end
    end
    if nargout>3, modes{branch}=branchModes; end
    if ~isempty(combined)
        rows=[rows etapeCalcul('Regroupement des pôles conjugués', ...
            {'ce^{pt}+\bar c e^{\bar p t}=2\Re\{ce^{pt}\}'}, {}, combined)]; %#ok<AGROW>
    end
    signals(branch)=x;
    steps{branch}=rows;
end
end

function partners=pairesConjuguees(poles,coefficients,orders)
partners=zeros(size(orders));
for j=1:numel(poles)
    p=poles(j);
    if partners(j) || ~isAlways(imag(p)~=0,'Unknown','false'), continue; end
    match=find(orders==orders(j) & isAlways(poles==conj(p),'Unknown','false') & ...
        isAlways(coefficients==conj(coefficients(j)),'Unknown','false'),1);
    if isempty(match), continue; end
    partners(j)=match;
    partners(match)=j;
end
end

function [x,rows,terms]=partiePolynomiale(quotient,s,t)
x=sym(0); rows={}; terms={};
if isequal(quotient,sym(0)), return; end
[c,power]=coeffs(quotient,s);
for j=1:numel(power)
    k=double(polynomialDegree(power(j),s));
    impulse=dirac(t);
    id='dirac';
    if k>0
        impulse=diff(impulse,t,k);
        id='derivee';
    end
    y=c(j)*impulse;
    x=x+y;
    terms{end+1}=c(j)*power(j); %#ok<AGROW>
    rows=[rows etapeLaplace(id,{}, {transition(latexCalcul(terms{end}),y)})]; %#ok<AGROW>
end
end

function [y,rows]=inverserTerme(p,c,k,right,s,t,frequencyText)
base=c*t^(k-1)*exp(p*t)/factorial(sym(k-1));
if right, y=base*heaviside(t); else, y=-base*heaviside(-t); end
parameters={['p=' latexCalcul(p) ',\quad C=' latexCalcul(c)]};
if k==1
    id='exponentielle';
    if ~right, id='exponentielleG'; end
    if isAlways(p==0,'Unknown','false')
        id='echelon';
        if ~right, id='echelonG'; end
    end
    if right
        parameters=[{'\frac{C}{s-p}\longleftrightarrow Ce^{pt}u(t)'} parameters];
    end
    rows=etapeLaplace(id,parameters,{transition(frequencyText,y)});
    return
end
id='exponentielleP';
if k>2
    id='ponderee';
    parameters{end+1}=['n=' num2str(k-1)];
end
if right
    rows=etapeLaplace(id,parameters,{transition(frequencyText,y)});
else
    reflectedFreq=(-1)^k*c/(s+p)^k;
    reflectedTime=subs(y,t,-t);
    parameters{1}=['p=' latexCalcul(-p) ',\quad C=' latexCalcul((-1)^k*c)];
    rows=[etapeLaplace(id,parameters,{transition(latexCalcul(reflectedFreq),reflectedTime)}) ...
        etapeLaplace('inversion',{}, {transition(frequencyText,y)})];
end
end

function eq=transition(frequencyText,time)
eq=[notationCours(frequencyText) '\longleftrightarrow ' notationCours(latexCalcul(time))];
end
