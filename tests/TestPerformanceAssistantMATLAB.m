classdef TestPerformanceAssistantMATLAB < matlab.unittest.TestCase
    methods (TestMethodSetup)
        function addProject(testCase)
            root=fileparts(fileparts(mfilename('fullpath')));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(root));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'src')));
        end
    end

    methods (Test)
        function inverseFourierDifferee(testCase)
            for input={'0.5/(sqrt(2)+1i*w)+3/(2+1i*w)^2', ...
                    'a/(1+1i*w)','rect(w,3)+delta(w-2)'}
                [rows,formula,~,copy,draw]=fourierInverse(input{1},{});
                [tracedRows,tracedFormula,data,tracedCopy]=fourierInverse(input{1},{},true);
                testCase.verifyEqual(rows,tracedRows);
                testCase.verifyEqual(formula,tracedFormula);
                testCase.verifyEqual(copy,tracedCopy);
                testCase.verifyTrue(isequaln(draw(),data));
            end
        end

        function axesSpectreDifferes(testCase)
            fig=AssistantMATLAB;
            testCase.addTeardown(@() delete(fig));
            spectrum=findall(fig,'Type','uitab','Title','Spectre de Fourier');
            testCase.verifyEmpty(findall(spectrum,'Type','axes'));
            tabs=spectrum.Parent;
            tabs.SelectedTab=spectrum;
            tabs.SelectionChangedFcn(tabs,struct('NewValue',spectrum));
            testCase.verifyNumElements(findall(spectrum,'Type','axes'),4);
        end

        function carteConservee(testCase)
            fig=AssistantMATLAB;
            testCase.addTeardown(@() delete(fig));
            mode=findall(fig,'Type','uidropdown','Value','Fourier');
            op=findall(fig,'Type','uidropdown','Value','Directe');
            input=findall(fig,'Tag','equationSignal');
            button=findall(fig,'Text','RESOUDRE');
            component=findall(fig,'Type','uidropdown','Value','Partie réelle');
            cases={'Laplace','3*s/(s^2-s-2)','Pôles-zéros et RdC','Signal temporel'; ...
                'Z','1/((1-q/2)*(1-2*q))','Pôles-zéros et ROC','Signal discret'};
            for k=1:size(cases,1)
                mode.Value=cases{k,1}; mode.ValueChangedFcn(mode,[]);
                op.Value='Inverse'; op.ValueChangedFcn(op,[]);
                input.Value=cases{k,2}; button.ButtonPushedFcn(button,[]);
                map=findall(findall(fig,'Type','uitab','Title',cases{k,3}),'Type','axes');
                signal=findall(findall(fig,'Type','uitab','Title',cases{k,4}),'Type','axes');
                children=map.Children;
                testCase.assertNotEmpty(children);
                component.Value='Module'; component.ValueChangedFcn(component,[]);
                testCase.verifyEqual(map.Children,children);
                testCase.verifyEqual(signal.Title.String,'Module');
                component.Value='Partie réelle'; component.ValueChangedFcn(component,[]);
            end
        end
    end
end
