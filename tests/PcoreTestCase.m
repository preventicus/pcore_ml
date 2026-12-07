classdef (Abstract) PcoreTestCase < matlab.unittest.TestCase
    %PCORETESTCASE  Base class of all test classes of the pcore library.
    %
    %   It adds the folder toolbox to the path for the time of the tests, so
    %   that neither the tests nor the user have to call addpath, and finds
    %   the files in the folder fixtures.

    methods (TestClassSetup)
        function addToolboxToPath(testCase)
            import matlab.unittest.fixtures.PathFixture
            projectFolder = fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(PathFixture(fullfile(projectFolder, "toolbox")));
        end
    end

    methods (Static)
        function file = fixture(name)
            %FIXTURE  Full name of a file in the folder fixtures.
            file = fullfile(fileparts(mfilename("fullpath")), "fixtures", name);
        end
    end
end
