function fig = PrototypeSchemas(domain,accept,initialJson)
% Ouvrir le prototype autonome et recevoir son graphe dans UserData.
if nargin<1, domain='laplace'; end
if nargin<2, accept=[]; end
if nargin<3, initialJson=''; end
start = tic;
root = fileparts(mfilename('fullpath'));
fig = uifigure('Name','Schémas fonctionnels — ports réglables', ...
    'Position',[80 100 1150 670], 'Color',[0.95 0.97 0.98]);
layout = uigridlayout(fig,[1 1],'Padding',[0 0 0 0]);
editor = uihtml(layout,'Tag','PrototypeSchemasHTML');
fig.UserData = struct('schema',[],'schemaJson','','diagnostic',[]);
editor.HTMLEventReceivedFcn = @receive;
editor.Data=struct('domain',domain,'integrated',~isempty(accept),'json',initialJson);
editor.HTMLSource = fullfile(root,'web','index.html');

    function receive(~,event)
        data = fig.UserData;
        switch event.HTMLEventName
            case 'diagnosticErreur'
                warning('PrototypeSchemas:Ouverture','%s',event.HTMLEventData.message);
            case 'pret'
                data.diagnostic = event.HTMLEventData;
                data.diagnostic.ouvertureMs = toc(start)*1000;
                fig.UserData = data;
            case 'schema'
                data.schemaJson = event.HTMLEventData.json;
                schema = jsondecode(data.schemaJson);
                data.schema = schema;
                fig.UserData = data;
                if ~isempty(accept)
                    accept(schema,data.schemaJson);
                    delete(fig);
                    return
                end
                message = sprintf('MATLAB a reçu %d blocs et %d fils.', ...
                    numel(schema.nodes),numel(schema.links));
                fprintf('%s\n%s\n',message,data.schemaJson);
                sendEventToHTMLSource(editor,'schemaRecu',struct('message',message));
        end
    end
end
