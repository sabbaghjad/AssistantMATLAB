function text=decimalFrequentiel(value)
% Écrire un résultat numérique approché sans le convertir en fraction.
parts=strsplit(sprintf('%.8g',value),'e');
text=strrep(parts{1},'.','{,}');
if numel(parts)==2
    text=[text '\times 10^{' num2str(str2double(parts{2})) '}'];
end
end
