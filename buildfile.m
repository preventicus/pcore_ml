function plan = buildfile
    %BUILDFILE  Build plan of the pcore library for MATLAB.
    %
    %   buildtool check   runs the Code Analyzer on the toolbox and the tests
    %   buildtool test    runs all tests
    %   buildtool         runs both
    %
    %   The tests add the toolbox to the path themselves. SpecTest needs the
    %   pcore specification, see its help.

    import matlab.buildtool.tasks.CodeIssuesTask
    import matlab.buildtool.tasks.TestTask

    plan = buildplan();
    plan("check") = CodeIssuesTask(["toolbox", "tests", "buildfile.m"]);
    plan("test") = TestTask("tests");
    plan.DefaultTasks = ["check", "test"];
end
