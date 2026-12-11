function varargout=fourierProprietes(raw,known)
% Les parcours certifiés conservent leur démarche et leur rendu.
q=regexprep(char(raw),'\s+','');
parts=strsplit(q,';');
op=regexprep(parts{1},'^[xy]\(t\)=','');
if numel(parts)==2 && contains(op,'x(')
    elementary=~isempty(regexp(op,'^(?:x\([^()]+\)|diff\(x\(t\),t,\d+\)|t\*x\(t\)|x\(t\)\^2|x\(t\)@x\(t\)|conv\(x\(t\),x\(t\)\)|exp\([^()]+\)\*x\(t\)|x\(t\)\*cos\([^()]+\))$','once'));
    if ~elementary || startsWith(parts{2},'x(t)=')
        [varargout{1:nargout}]=fourierComposee(raw,known); return
    end
elseif numel(parts)==1 && (startsWith(op,'diff(') || startsWith(op,'conv(') || ...
        (~isempty(regexp(op,'\)\*\s*(?:cos|sin)\(','once')) && numel(regexp(op,'(?:cos|sin)\('))>1))
    [varargout{1:nargout}]=fourierComposee(raw,known); return
end
try
    [varargout{1:nargout}]=fourierProprietesSimple(raw,known);
catch original
    try
        [varargout{1:nargout}]=fourierComposee(raw,known);
    catch extension
        error('Fourier : %s (%s)',extension.message,original.message);
    end
end
end
