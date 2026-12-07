function plan = buildfile
    %BUILDFILE  Build plan of the pcore library for MATLAB.
    %
    %   buildtool check   runs the Code Analyzer on the toolbox and the tests
    %   buildtool test    runs all tests
    %   buildtool         runs both
    %   buildtool generate  writes the protobuf classes of pcore.proto again
    %   buildtool package   writes release/pcore-<version>.mltbx for a release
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
    plan("package") = matlab.buildtool.Task( ...
        Description="Package the toolbox as release/pcore-<version>.mltbx", ...
        Actions=@packageToolboxFile);
    plan.DefaultTasks = ["check", "test"];
end

function packageToolboxFile(context)
    %PACKAGETOOLBOXFILE  Write the toolbox file that users install.
    %
    %   The version has the major and minor number of the specification in
    %   .pcore-version, so that it tells which files the library reads. The
    %   third number counts the releases of this library for that version of
    %   the specification, whose own third number only stands for changes of
    %   its text. Without further input it is 0. For another one, set the
    %   environment variable PCORE_ML_VERSION, e.g. to 2.3.1 or v2.3.1; the
    %   release workflow sets it from the tag. A toolbox file takes three
    %   numbers only.
    %
    %   The file holds the folder toolbox and the LICENSE, which must go with
    %   every copy. It is written with the newest release, but installs from
    %   R2022b on.

    arguments
        context (1,1) matlab.buildtool.TaskContext
    end

    projectFolder = context.Plan.RootFolder;
    specVersion = extractAfter(strip(string(fileread(fullfile(projectFolder, ".pcore-version")))), "v");
    specNumbers = split(specVersion, ".");
    majorMinor = specNumbers(1) + "." + specNumbers(2);
    % The release workflow passes the tag, which starts with "v".
    toolboxVersion = regexprep(string(getenv("PCORE_ML_VERSION")), "^v", "");
    if toolboxVersion == ""
        toolboxVersion = majorMinor + ".0";
    end
    isValid = ~isempty(regexp(toolboxVersion, "^\d+\.\d+\.\d+$", "once")) ...
        && startsWith(toolboxVersion, majorMinor + ".");
    if ~isValid
        error("pcore:build:invalidVersion", ...
            "The version %s must have three numbers and start with %s, the version of the specification.", ...
            toolboxVersion, majorMinor);
    end

    % The LICENSE lies next to the folder toolbox, so both are copied into one folder.
    stagingFolder = fullfile(projectFolder, "build", "package", "pcore");
    if isfolder(stagingFolder)
        rmdir(stagingFolder, "s");
    end
    copyfile(fullfile(projectFolder, "toolbox"), stagingFolder);
    copyfile(fullfile(projectFolder, "LICENSE"), stagingFolder);

    % The identifier names the toolbox for the Add-On Manager and never changes.
    options = matlab.addons.toolbox.ToolboxOptions(stagingFolder, "b9c40306-f539-409b-92d3-150a5e9af243");
    options.ToolboxName = "pcore for MATLAB";
    options.ToolboxVersion = toolboxVersion;
    options.Summary = "Read and write pcore, the Preventicus file format for time-based sensor data";
    options.Description = "Reads, writes, compresses and validates pcore data (PPG, accelerometer, ECG) " ...
        + "according to version " + specVersion + " of the specification, " ...
        + "https://github.com/preventicus/pcore. Needs no other toolbox.";
    options.AuthorName = "Preventicus GmbH";
    options.AuthorCompany = "Preventicus GmbH";
    options.MinimumMatlabRelease = "R2022b";
    options.ToolboxMatlabPath = stagingFolder;
    % Files that macOS adds to folders are no part of the library.
    options.ToolboxFiles = options.ToolboxFiles(~endsWith(options.ToolboxFiles, ".DS_Store"));
    outputFolder = fullfile(projectFolder, "release");
    if ~isfolder(outputFolder)
        mkdir(outputFolder);
    end
    options.OutputFile = fullfile(outputFolder, "pcore-" + toolboxVersion + ".mltbx");
    matlab.addons.toolbox.packageToolbox(options);
    fprintf("Wrote %s\n", options.OutputFile);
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
