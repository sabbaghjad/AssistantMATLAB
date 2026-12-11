function verifierErgonomieUI(destination)
% Vérifie le repli, l’aide contextuelle et les parcours aux deux tailles.
if ~isfolder(destination), mkdir(destination); end
fig=AssistantMATLAB;
cleanup=onCleanup(@() delete(fig));
fig.Position=[24 42 1500 820];
drawnow;
exportapp(fig,fullfile(destination,'bureau.png'));
fig.Position=[24 42 860 590];
drawnow;
helpText=findall(fig,'Tag','aideSaisie');
helpButton=findall(fig,'Tag','toggleAide');
input=findall(fig,'Tag','equationSignal');
toggle=findall(fig,'Tag','toggleSaisie');
mode=findall(fig,'Type','uidropdown','Value','Fourier');
op=findall(fig,'Type','uidropdown','Value','Directe');
solve=findall(fig,'Tag','resoudre');
assert(helpText.Position(4)>=100);
helpButton.ButtonPushedFcn(helpButton,[]);
assert(strcmp(helpText.Visible,'off'));
helpButton.ButtonPushedFcn(helpButton,[]);
assert(strcmp(helpText.Visible,'on'));
original=input.Value;
toggle.ButtonPushedFcn(toggle,[]);
assert(strcmp(toggle.Text,'Afficher la saisie'));
toggle.ButtonPushedFcn(toggle,[]);
assert(strcmp(toggle.Text,'Replier la saisie') && strcmp(input.Value,original));
for domain={'Fourier','Z','Laplace'}
    mode.Value=domain{1}; mode.ValueChangedFcn(mode,[]);
    for operation=reshape(cellstr(string(op.Items)),1,[])
        op.Value=operation{1}; op.ValueChangedFcn(op,[]);
        calcul=findall(fig,'Tag','zInterpretation');
        expected=syntaxReminder(mode.Value,op.Value,calcul.Value);
        assert(~any(contains(string(expected),';')),'Ancienne syntaxe dans l’aide.');
        assert(isequal(string(helpText.Value(:)),string(expected(:))), ...
            'Aide incohérente : %s / %s',mode.Value,op.Value);
    end
end
mode.Value='Z'; mode.ValueChangedFcn(mode,[]);
op.Value='Inverse'; op.ValueChangedFcn(op,[]);
input.Value='1/((1-q/2)*(1-2*q))';
solve.ButtonPushedFcn(solve,[]); drawnow;
exportapp(fig,fullfile(destination,'portable-z.png'));
mode.Value='Fourier'; mode.ValueChangedFcn(mode,[]);
op.Value='Directe'; op.ValueChangedFcn(op,[]);
open=findall(fig,'Text','Dessiner une fenêtre');
open.ButtonPushedFcn(open,[]);
editor=findall(groot,'Type','figure','Name','Dessiner le signal');
assert(isscalar(editor));
editorCleanup=onCleanup(@() delete(editor));
drawnow;
exportapp(editor,fullfile(destination,'editeur-signal.png'));
disp('Ergonomie, aide complète et tailles contrôlées.');

end
