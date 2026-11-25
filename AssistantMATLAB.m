function fig = AssistantMATLAB
% Lancer l’assistant ELE-265 depuis le dossier du projet.
root=fileparts(mfilename('fullpath'));
addpath(fullfile(root,'src'),fullfile(root,'tests'));
fig=Version2();
end
