function rows=etapeZ(index,parameters,calculation)
C=catalogueZ;
rows=etapeCalcul(C(index).titre,{C(index).paire},parameters,calculation);
end
