function [rows,formula,data,copyText,samplePlot]=fourierInverse(raw,parameters,trace)
% Inverse bilatérale avec la convention 1/(2*pi) et les paires du cours.
if nargin<3, trace=false; end
t=sym('t','real'); w=sym('omega','real'); j=sym(1i);
twoPi=2*sym(pi);
raw=regexprep(char(raw),'\s+','');
raw=regexprep(raw,'^[XxYy]\((w|omega|ω)\)=','');
raw=regexprep(raw,'(?<!\w)(w|ω)(?!\w)','omega');
if isempty(raw) || contains(raw,';')
    error('Saisir un spectre X(omega) et écrire les valeurs directement dans la formule.');
end
parts={}; level=0; start=1;
for k=1:numel(raw)
    ch=raw(k);
    if ch=='(', level=level+1; elseif ch==')', level=level-1; end
    if level<0, error('Vérifier les parenthèses du spectre.'); end
    if level==0 && k>start && ismember(ch,'+-') && ~ismember(raw(k-1),'*/^+-') ...
            && isempty(regexp(raw(start:k-1),'\d[eE]$','once'))
        parts{end+1}=raw(start:k-1); %#ok<AGROW>
        start=k;
    end
end
if level~=0, error('Vérifier les parenthèses du spectre.'); end
parts{end+1}=raw(start:end);
data=struct('t',[],'x',[],'w',[],'X',[],'spectralImpulses',zeros(0,2), ...
    'temporalImpulses',zeros(0,2),'canPlot',false);
rows={}; filterComments={}; pieces=cell(size(parts)); copyPieces=pieces;
if numel(parts)>1
    rows=[rows etapeCalcul('Linéarité',{paireFourier('Linéarité')},{}, ...
        {'x(t)=\sum_k x_k(t)'})];
end
x=sym(0); X=sym(0); timeNodes=sym(zeros(0,2)); freqNodes=timeNodes;
spectralEdges=sym([]);
for k=1:numel(parts)
    input=parts{k};
    if contains(input,'repliques')
        [input,filterSteps,filterComment]=filtrerSpectreEchantillonne(input,parameters);
        rows=[rows filterSteps];
        if ~isempty(filterComment), filterComments{end+1}=filterComment; end
    end
    phase=regexp(input,'^(.*)\*exp\((.*)\)$','tokens','once');
    delay=sym(0);
    if ~isempty(phase) && contains(phase{1},'sinc(')
        input=phase{1};
        exponent=expressionSpectrale(phase{2},w,parameters);
        delay=simplify(j*diff(exponent,w));
        if has(delay,w) || ~isAlways(simplify(exponent+j*w*delay)==0)
            error('Le facteur exponentiel du sinc doit être un décalage temporel.');
        end
    end
    card=regexp(input,'^(.*)\*sinc\((.*)\)\^(1|2)$','tokens','once');

    if ~isempty(regexpi(input,'(?:rect(?:angle)?|trian(?:gle)?|sinc(?:pi)?)\(','once'))
        squared=endsWith(input,')^2');
        src=input;
        if squared, src=src(1:end-2); end
        src=regexprep(src,'\<omega\>','t');
        if startsWith(src,'+'), src=src(2:end); end
        names=regexp(src,'[A-Za-z]\w*','match');
        relevant=cellfun(@(p) ismember(strtrim(extractBefore(string(p),'=')),string(names)),parameters);
        if ~isempty(card)
            A=expressionSpectrale(card{1},w,parameters);
            arg=expressionSpectrale(card{2},w,parameters);
            B=simplify(diff(arg,w));
            if has(A,w) || has(B,w) || ~isAlways(simplify(arg-B*w)==0) || isequal(B,sym(0))
                error('Saisir le sinc sous la forme A*sinc(B*omega)^n.');
            end
            tr=struct('amp',A,'width',abs(B),'center',sym(0),'shape','sinc','mod','');
            squared=strcmp(card{3},'2');
        else
            sol=fourierFenetres(src,parameters(relevant),false);
            tr=sol.terms;
        end
        if numel(tr)~=1 || ~isempty(tr.mod) || (squared && ~strcmp(tr.shape,'sinc'))
            error('Utiliser des rectangles ou triangles non modulés, ou un sinc éventuellement au carré.');
        end
        A=tr.amp; B=tr.width; center=tr.center;
        params={['A=' latexCalcul(A)]};
        if strcmp(tr.shape,'sinc')
            if squared
                title='Triangle'; tau=4*B;
                y=A*triangle(t,tau)/(2*B);
                pieces{k}=[latexCalcul(A/(2*B)) '\Lambda_{' latexCalcul(tau) '}(t)'];
                copyPieces{k}=sprintf('%s*trian(t,%s)',char(A/(2*B)),char(tau));
            else
                title='Rectangle'; tau=2*B;
                y=A*rect(t,tau)/(2*B);
                pieces{k}=[latexCalcul(A/(2*B)) '\Pi_{' latexCalcul(tau) '}(t)'];
                copyPieces{k}=sprintf('%s*rect(t,%s)',char(A/(2*B)),char(tau));
            end
            F=A*cardinal(B*w)^(1+squared);
            refs={paireFourier(title)};
            params{end+1}=['\tau=' latexCalcul(tau)];
        else
            power=1+strcmp(tr.shape,'trian');
            if power==1
                title='Sinc'; F=A*rect(w-center,B);
            else
                title='Triangle · Dualité'; F=A*triangle(w-center,B);
            end
            gain=A*B/(twoPi*power); scale=B/(2*power);
            spectralEdges=[spectralEdges center-B/2 center+B/2]; %#ok<AGROW>
            y=gain*cardinal(scale*t)^power*exp(j*center*t);
            suffix=''; if power==2, suffix='^2'; end
            pieces{k}=[latexCalcul(gain) '\,\mathrm{sinc}' suffix '\left(' latexCalcul(scale) 't\right)'];
            copyPieces{k}=sprintf('(%s)*sinc((%s)*t)',char(gain),char(scale));
            if power==2, copyPieces{k}=[copyPieces{k} '^2']; end
            if power==1, refs={paireFourier('Sinc')};
            else, refs={paireFourier('Triangle'),paireFourier('Dualité')}; end
            if power==1
                params{end+1}=['\omega_b=' latexCalcul(B) ',\quad\omega_0=' latexCalcul(center)];
            else
                params{end+1}=['\tau=' latexCalcul(B) ',\quad\omega_0=' latexCalcul(center)];
            end
            if ~isequal(center,sym(0))
                title=[title ' · Modulation']; refs{end+1}=paireFourier('Modulation');
                pieces{k}=[pieces{k} 'e^{j(' latexCalcul(center) ')t}'];
                copyPieces{k}=[copyPieces{k} sprintf('*exp(1i*(%s)*t)',char(center))];
            end
        end
        if ~isequal(delay,sym(0))
            y=subs(y,t,t-delay);
            F=F*exp(-j*w*delay);
            refs{end+1}=paireFourier('Décalage');
            title=[title ' · Décalage'];
            params{end+1}=['t_0=' latexCalcul(delay)];
            shifted=['(t-(' char(delay) '))'];
            copyPieces{k}=regexprep(copyPieces{k},'\<t\>',shifted);
            pieces{k}=strrep(pieces{k},'(t)',['\left(t-(' latexCalcul(delay) ')\right)']);
        end
        x=x+y; X=X+F;
    else
        F=expressionRationnelleZ(regexprep(input,'\<delta\(','dirac('));
        F=subs(F,sym('omega'),w);
        for parameter=parameters
            p=split(string(parameter{1}),'=');
            if numel(p)~=2 || ismember(strtrim(p(1)),["w","omega","t","i","j","pi"])
                error('Paramètre attendu sous la forme a=2.');
            end
            F=subs(F,expressionRationnelleZ(strtrim(p(1))),expressionRationnelleZ(strtrim(p(2))));
        end
        if has(F,sym('t')), error('Saisir un spectre en fonction de w.'); end
        nodes=findSymType(F,'dirac');
        params={};
        if isequal(F,sym(0))
            title='Linéarité'; refs={paireFourier(title)};
            y=sym(0);
        elseif ~isempty(nodes)
            if numel(nodes)~=1, error('Saisir une somme de Dirac pondérés.'); end
            args=children(nodes);
            if numel(args)~=1, error('Utiliser un Dirac sans dérivée.'); end
            arg=args{1}; slope=diff(arg,w);
            if has(slope,w) || isAlways(slope==0,'Unknown','false')
                error('Utiliser un Dirac à argument affine en w.');
            end
            center=simplify(-subs(arg,w,0)/slope);
            coefficient=simplify(F/nodes);
            if has(coefficient,nodes), error('Utiliser une somme de Dirac pondérés.'); end
            weight=simplify(subs(coefficient,w,center)/abs(slope));
            freqNodes(end+1,:)=[center weight];
            title='Exponentielle complexe'; refs={paireFourier(title)};
            y=weight/twoPi*exp(j*center*t);
            params={['\omega_0=' latexCalcul(center) ',\quad A=' latexCalcul(weight)]};
        elseif ~has(F,w)
            title='Dirac'; refs={paireFourier(title)};
            timeNodes(end+1,:)=[sym(0) F];
            y=F*dirac(t); X=X+F;
        else
            [num,den]=numden(F);
            degree=polynomialDegree(den,w);
            if has(num,w) || ~ismember(double(degree),[1 2])
                error('Paire inverse non reconnue. Utiliser des fenêtres, des sinc, des raies ou des fractions exponentielles du premier ordre et leur carré.');
            end
            n=double(degree);
            lead=diff(den,w,n)/factorial(n);
            offset=simplify(subs(diff(den,w,n-1),w,0)/(factorial(n)*lead));
            if ~isAlways(simplify(den-lead*(w+offset)^n)==0,'Unknown','false')
                error('Décomposer la fraction en termes à un seul pôle avant la saisie.');
            end
            A=simplify(num*j^n/lead); a=simplify(j*offset);
            if isAlways(imag(a)~=0,'Unknown','false') || isAlways(a==0,'Unknown','false')
                error('Le taux de décroissance doit être réel et non nul.');
            end
            title='Exponentielles causales'; key=title;
            if n==2, key='Exponentielle causale pondérée par t'; end
            refs={paireFourier(key)};
            v=t;
            if isAlways(a<0,'Unknown','false') || startsWith(char(a),'-')
                title=[title ' · Inversion']; refs{end+1}=paireFourier('Inversion');
                a=-a; A=(-1)^n*A; v=-t;
            end
            y=A*v^(n-1)*exp(-a*v)*heaviside(v);
            params={['A=' latexCalcul(A) ',\quad a=' latexCalcul(a) ',\quad a>0']};
            X=X+F;
        end
        if isempty(timeNodes) || isempty(findSymType(y,'dirac')), x=x+y; end
        pieces{k}=latexCalcul(y);
        copyPieces{k}=strrep(char(y),'heaviside(','u(');
    end
    label='x(t)';
    if numel(parts)>1, label=['x_{' num2str(k) '}(t)']; end
    rows=[rows etapeCalcul(title,refs,params,{[label '=' pieces{k}]})]; %#ok<AGROW>
end
formula=['x(t)=' strrep(strjoin(pieces,'+'),'+-','-')];
copyText=['x(t)=' strrep(strjoin(copyPieces,'+'),'+-','-')];
if numel(parts)>1, rows=[rows etapeCalcul('Somme',{},{},{formula})]; end
for k=1:numel(filterComments), rows{end+1}={'text',filterComments{k}}; end
if nargout>4
    samplePlot=@() tracerInverse(data,x,X,t,w,spectralEdges,timeNodes,freqNodes);
end
if trace
    data=tracerInverse(data,x,X,t,w,spectralEdges,timeNodes,freqNodes);
end
end

function data=tracerInverse(data,x,X,t,w,spectralEdges,timeNodes,freqNodes)
if isempty(setdiff(symvar([x X spectralEdges reshape(timeNodes,1,[]) reshape(freqNodes,1,[])]),[t w]))
    data.t=linspace(-12,12,2401);
    edges=double([spectralEdges reshape(freqNodes(:,1),1,[])]);
    extent=max([20 abs(edges)*1.2]);
    data.w=unique([linspace(-extent,extent,2401) edges]);
    data.x=samples(x,t,data.t); data.X=samples(X,w,data.w);
    data.temporalImpulses=double(timeNodes); data.spectralImpulses=double(freqNodes);
    data.canPlot=true;
end
end

function value=rect(v,width)
value=heaviside(v+width/2)-heaviside(v-width/2);
end

function value=triangle(v,width)
height=1-2*abs(v)/width;
value=(height+abs(height))/2;
end

function value=cardinal(v)
value=piecewise(v==0,1,sin(v)/v);
end

function values=samples(expr,variable,grid)
try
    fn=matlabFunction(expr,'Vars',variable);
    values=fn(grid)+zeros(size(grid));
catch
    values=double(subs(expr,variable,grid));
end
end
