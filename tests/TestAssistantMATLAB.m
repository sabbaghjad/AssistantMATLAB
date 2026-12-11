classdef TestAssistantMATLAB < matlab.unittest.TestCase
    properties (TestParameter)
        scenario = {'testerDemarches','testerDensite','testerDessin', ...
            'testerEchantillonnage','testerEquationDifferencesZ', ...
            'testerEquationDifferentielleLaplace','testerFourier', ...
            'testerFourierProprietes','testerLaplace','testerRealisationsZ', ...
            'testerReponsesLaplace','testerZ','testerTranche1','testerSchemasBlocs'};
    end
    methods (Test)
        function testScenario(testCase,scenario)
            root=fileparts(fileparts(mfilename('fullpath')));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(root));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'src')));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'tests')));
            feval(scenario);
        end
    end
end
