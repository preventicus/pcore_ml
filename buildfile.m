function plan = buildfile
    %BUILDFILE  Build plan of the pcore library for MATLAB.
    %
    %   buildtool check   runs the Code Analyzer on the toolbox and the tests
    %   buildtool test    runs all tests
    %   buildtool         runs both
    %   buildtool generate  writes the protobuf classes of pcore.proto again
    %
    %   The tests add the toolbox to the path themselves. SpecTest needs the
    %   pcore specification, see its help.

    import matlab.buildtool.tasks.CodeIssuesTask
    import matlab.buildtool.tasks.TestTask

    plan = buildplan();
    plan("check") = CodeIssuesTask(["toolbox", "tests", "buildfile.m"]);
    plan("test") = TestTask("tests");
    plan("generate") = matlab.buildtool.Task( ...
        Description="Generate toolbox/+pcore/+pb from pcore.proto with matlab-protobuf", ...
        Actions=@generateCodec);
    plan.DefaultTasks = ["check", "test"];
end

function generateCodec(context)
    %GENERATECODEC  Write the protobuf classes and their runtime functions again.
    %
    %   Needed after a change of pcore.proto or for a new version of
    %   matlab-protobuf (https://github.com/merschel/matlab-protobuf). Its
    %   toolbox must be installed or on the path, and protoc must be installed.
    %   The pcore repository is searched like in tests/SpecTest.m. The result is
    %   committed, so that users of this library need neither.

    arguments
        context (1,1) matlab.buildtool.TaskContext
    end

    if isempty(which("protogen.generate"))
        error("pcore:build:generatorNotFound", ...
            "matlab-protobuf was not found. Install its toolbox file or add its folder toolbox to the path.");
    end
    projectFolder = context.Plan.RootFolder;
    candidates = [string(getenv("PCORE_SPEC_DIR")), ...
        fullfile(projectFolder, "build", "pcore-spec"), ...
        fullfile(fileparts(projectFolder), "pcore")];
    protoFiles = fullfile(candidates(candidates ~= ""), "protobuf_definitions", "pcore.proto");
    protoFiles = protoFiles(isfile(protoFiles));
    if isempty(protoFiles)
        error("pcore:build:specNotFound", ...
            "pcore.proto was not found. Clone https://github.com/preventicus/pcore " ...
            + "and set the environment variable PCORE_SPEC_DIR to its folder.");
    end

    protogen.generate(protoFiles(1), OutputFolder=fullfile(projectFolder, "toolbox"), Namespace="pcore.pb");
    fprintf("Generated from %s with matlab-protobuf %s.\n", protoFiles(1), protogen.version());
end
