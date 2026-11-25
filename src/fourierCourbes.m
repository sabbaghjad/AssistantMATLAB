function [x,X]=fourierCourbes(terms,t,w)
% t en secondes, w en rad/s. Aux bords du rectangle, valeur demi-hauteur.
x=zeros(size(t)); X=complex(zeros(size(w)));
for term=terms
    A=double(term.amp); T=double(term.width); c=double(term.center); b=double(term.freq);
    if strcmp(term.shape,'sinc')
        x=x+A*sincELE(T*t);
        X=X+(A*pi/T)*(double(abs(w)<T)+0.5*double(abs(w)==T));
        continue
    end
    if strcmp(term.shape,'rect')
        edge=abs(t-c);
        shape=double(edge<T/2)+0.5*double(edge==T/2);
        env=@(v) A*T.*sincELE(v*T/2).*exp(-1i*v*c);
    else
        shape=max(1-2*abs(t-c)/T,0);
        env=@(v) A*T/2.*sincELE(v*T/4).^2.*exp(-1i*v*c);
    end
    switch term.mod
        case 'cos', gain=cos(b*t); Y=(env(w-b)+env(w+b))/2;
        case 'sin', gain=sin(b*t); Y=(env(w-b)-env(w+b))/(2i);
        case 'cosplus', gain=1+cos(b*t); Y=env(w)+(env(w-b)+env(w+b))/2;
        otherwise, gain=1; Y=env(w);
    end
    x=x+A*shape.*gain; X=X+Y;
end
end
function y=sincELE(v)
y=ones(size(v)); nz=v~=0; y(nz)=sin(v(nz))./v(nz);
end
