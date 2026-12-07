classdef SpecTest < matlab.unittest.TestCase
    %SPECTEST  Run the language-independent test cases of the pcore specification.
    %
    %   The test cases are the JSON files in the folder unittest of the
    %   pcore repository (https://github.com/preventicus/pcore) at the tag
    %   named in the file .pcore-version. The repository is searched in
    %     1. the folder named by the environment variable PCORE_SPEC_DIR,
    %     2. build/pcore-spec in this project,
    %     3. the folder pcore next to this project.
    %
    %   All comparisons are exact, because pcore is a lossless format.

    properties (TestParameter)
        % One entry per test case of the specification: its file and its
        % one-based position in that file.
        SpecCase = SpecTest.listCases()
    end

    properties
        % Test cases per file, read without rounding 64-bit integers.
        CasesByFile dictionary = dictionary(string.empty, cell.empty)
    end

    methods (TestClassSetup)
        function addToolboxToPath(testCase)
            import matlab.unittest.fixtures.PathFixture
            projectFolder = fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(PathFixture(fullfile(projectFolder, "toolbox")));
        end

        function readCases(testCase)
            files = SpecTest.listFiles();
            for file = files'
                text = join(readlines(file, Encoding="UTF-8"), newline);
                decoded = pcore.internal.json.decode(text);
                testCase.CasesByFile(file) = {SpecTest.toCell(decoded.tests)};
            end
        end
    end

    methods (Test)
        function reproducesSpecCase(testCase, SpecCase) %#ok<naming.variable.casing> must match the name of the TestParameter property
            cases = testCase.CasesByFile(SpecCase.File);
            spec = cases{1}{SpecCase.Index};
            specInput = spec.input;
            toInt64 = @pcore.internal.json.toInt64;

            switch string(spec.operation)
                case "compress_timestamps"
                    [firstMs, outerMs, innerMs, sectionsSizes] = ...
                        pcore.internal.compressTimestamps(toInt64(specInput.unix_timestamps, "input"));
                    expected = spec.expected;
                    testCase.verifyEqual(firstMs, toInt64(expected.first_unix_timestamp_ms, "expected"));
                    testCase.verifyEqual(outerMs, toInt64(expected.outer_sections_durations_ms, "expected"));
                    testCase.verifyEqual(innerMs, toInt64(expected.inner_sections_durations_ms, "expected"));
                    testCase.verifyEqual(sectionsSizes, toInt64(expected.sections_sizes, "expected"));

                case "decompress_timestamps"
                    timestamps = pcore.internal.decompressTimestamps( ...
                        toInt64(specInput.first_unix_timestamp_ms, "input"), ...
                        toInt64(specInput.outer_sections_durations_ms, "input"), ...
                        toInt64(specInput.inner_sections_durations_ms, "input"), ...
                        toInt64(specInput.sections_sizes, "input"));
                    testCase.verifyEqual(timestamps, toInt64(spec.expected.unix_timestamps, "expected"));

                case "compress_int_values"
                    [compressed, hasOverflow] = ...
                        pcore.internal.compressIntValues(toInt64(specInput.values, "input"));
                    testCase.verifyFalse(hasOverflow);
                    testCase.verifyEqual(compressed, toInt64(spec.expected.compressed_values, "expected"));

                case "decompress_int_values"
                    [values, hasOverflow] = ...
                        pcore.internal.decompressIntValues(toInt64(specInput.compressed_values, "input"));
                    testCase.verifyFalse(hasOverflow);
                    testCase.verifyEqual(values, toInt64(spec.expected.decompressed_values, "expected"));

                case "compress_double_values"
                    values = pcore.internal.json.toDouble(specInput.values, "input");
                    expected = pcore.internal.json.toDouble(spec.expected.compressed_values, "expected");
                    testCase.verifyEqual(SpecTest.compressDoubles(values), expected);

                case "decompress_double_values"
                    compressed = pcore.internal.json.toDouble(specInput.compressed_values, "input");
                    expected = pcore.internal.json.toDouble(spec.expected.decompressed_values, "expected");
                    testCase.verifyEqual(SpecTest.decompressDoubles(compressed), expected);

                case "compress_data"
                    data = SpecTest.buildDecompressed(specInput);
                    if isfield(spec, "expected")
                        testCase.verifyCompressed(pcore.compress(data), spec.expected);
                    else
                        testCase.verifyOutcome(@() pcore.compress(data), spec.expected_error);
                    end

                case "decompress_data"
                    dataPb = SpecTest.buildCompressed(specInput);
                    if isfield(spec, "expected")
                        testCase.verifyDecompressed(pcore.decompress(dataPb), spec.expected);
                    else
                        testCase.verifyOutcome(@() pcore.decompress(dataPb), spec.expected_error);
                    end

                case "read_file"
                    file = fullfile(SpecTest.findSpecFolder(), "unittest", string(specInput.file));
                    if isfield(spec, "expected")
                        testCase.verifyDecompressed(pcore.decompress(pcore.read(file)), spec.expected);
                    else
                        testCase.verifyOutcome(@() pcore.decompress(pcore.read(file)), spec.expected_error);
                    end

                otherwise
                    testCase.verifyFail("Unknown operation " + string(spec.operation));
            end
        end
    end

    methods (Access = private)
        function verifyOutcome(testCase, operation, expectedError)
            %VERIFYOUTCOME  Expect the named exception, or success for null.
            if isempty(expectedError)
                operation();
                return
            end
            identifiers = dictionary( ...
                ["InvalidDataException", "WrongValueException", "UnsupportedVersionException"], ...
                ["pcore:validation:invalidData", "pcore:validation:wrongValue", ...
                "pcore:validation:unsupportedVersion"]);
            testCase.verifyError(operation, identifiers(string(expectedError)));
        end

        function verifyCompressed(testCase, dataPb, expected)
            %VERIFYCOMPRESSED  Compare a Data message with the expected values.
            toInt64 = @pcore.internal.json.toInt64;
            container = dataPb.compressed_timestamps_container;
            testCase.verifyEqual(int64(container.first_unix_timestamp_ms), ...
                toInt64(expected.first_unix_timestamp_ms, "expected"));
            testCase.verifyEqual(int64(container.outer_sections_durations_ms), ...
                toInt64(expected.outer_sections_durations_ms, "expected"));
            testCase.verifyEqual(int64(container.inner_sections_durations_ms), ...
                toInt64(expected.inner_sections_durations_ms, "expected"));
            testCase.verifyEqual(int64(container.sections_sizes), ...
                toInt64(expected.sections_sizes, "expected"));

            expectedPb = SpecTest.buildCompressed(expected);
            testCase.verifyEqual( ...
                pcore.internal.normalizeSensors(dataPb.sensors, "compressed"), ...
                pcore.internal.normalizeSensors(expectedPb.sensors, "compressed"));
            if isfield(expected, "timezone_offset_min")
                testCase.verifyEqual(double(dataPb.metadata.timezone_offset_min), expected.timezone_offset_min);
            end
        end

        function verifyDecompressed(testCase, data, expected)
            %VERIFYDECOMPRESSED  Compare decompressed data with the expected values.
            expectedData = SpecTest.buildDecompressed(expected);
            testCase.verifyEqual(data.timestamps, expectedData.timestamps);
            testCase.verifyEqual( ...
                pcore.internal.normalizeSensors(data.sensors, "decompressed"), ...
                pcore.internal.normalizeSensors(expectedData.sensors, "decompressed"));
            if isfield(expected, "timezone_offset_min")
                testCase.verifyEqual(double(data.metadata.timezoneOffsetMin), expected.timezone_offset_min);
            end

            % Versions are only compared if they are listed; null means that
            % the version must not be set in the result.
            expectedMetadata = SpecTest.buildMetadata(expected);
            names = dictionary(["pcore_version", "min_reader_version"], ["pcoreVersion", "minReaderVersion"]);
            for name = keys(names)'
                if ~isfield(expectedMetadata, name)
                    continue
                end
                actual = [];
                if ~isempty(data.metadata)
                    actual = data.metadata.(names(name));
                end
                if isempty(expectedMetadata.(name))
                    testCase.verifyEmpty(actual, name + " must not be set.");
                else
                    expectedVersion = structfun(@uint32, expectedMetadata.(name), UniformOutput=false);
                    testCase.verifyEqual(actual, expectedVersion, name + " must be passed on unchanged.");
                end
            end
        end
    end

    methods (Static)
        function specFolder = findSpecFolder()
            %FINDSPECFOLDER  Folder of the pcore repository that holds unittest.
            projectFolder = fileparts(fileparts(mfilename("fullpath")));
            candidates = [string(getenv("PCORE_SPEC_DIR")), ...
                fullfile(projectFolder, "build", "pcore-spec"), ...
                fullfile(fileparts(projectFolder), "pcore")];
            for candidate = candidates
                if candidate ~= "" && isfolder(fullfile(candidate, "unittest"))
                    specFolder = candidate;
                    return
                end
            end
            error("pcore:test:specNotFound", ...
                "The pcore specification was not found. Clone https://github.com/preventicus/pcore " ...
                + "and set the environment variable PCORE_SPEC_DIR to its folder.");
        end

        function files = listFiles()
            %LISTFILES  Full names of the JSON files with test cases, as column.
            listing = dir(fullfile(SpecTest.findSpecFolder(), "unittest", "**", "*.json"));
            files = sort(string(fullfile({listing.folder}, {listing.name})))';
        end

        function parameters = listCases()
            %LISTCASES  Test parameters: one named entry per test case.
            %   The names are read with jsondecode, because the toolbox is
            %   not on the path yet when the parameters are created.
            parameters = struct();
            for file = SpecTest.listFiles()'
                decoded = jsondecode(fileread(file));
                cases = SpecTest.toCell(decoded.tests);
                [~, fileLabel] = fileparts(file);
                for idxCase = 1:numel(cases)
                    label = fileLabel + "_" + string(cases{idxCase}.operation) ...
                        + "_" + string(cases{idxCase}.name);
                    label = matlab.lang.makeValidName(label);
                    parameters.(label) = struct("File", file, "Index", idxCase);
                end
            end
        end

        function list = toCell(decoded)
            %TOCELL  Cell array of the elements of a decoded JSON array.
            %   jsondecode returns a struct array if all objects have the
            %   same fields and a cell array otherwise.
            if iscell(decoded)
                list = decoded(:);
            elseif isempty(decoded)
                list = cell(0, 1);
            else
                list = num2cell(decoded(:));
            end
        end

        function data = buildDecompressed(specInput)
            %BUILDDECOMPRESSED  Decompressed data from the input of compress_data.
            data = struct();
            data.timestamps = pcore.internal.json.toInt64( ...
                pcore.internal.getField(specInput, "unix_timestamps"), "unix_timestamps");
            data.sensors = SpecTest.buildSensors(specInput, "decompressed");
            metadata = SpecTest.buildMetadata(specInput);
            if ~isempty(metadata)
                data.metadata = metadata;
            end
        end

        function dataPb = buildCompressed(specInput)
            %BUILDCOMPRESSED  Data message from the input of decompress_data.
            dataPb = struct();
            containerFields = ["first_unix_timestamp_ms", "outer_sections_durations_ms", ...
                "inner_sections_durations_ms", "sections_sizes"];
            if any(isfield(specInput, containerFields))
                container = struct();
                for field = containerFields
                    container.(field) = pcore.internal.json.toInt64( ...
                        pcore.internal.getField(specInput, field), field);
                end
                dataPb.compressed_timestamps_container = container;
            else
                dataPb.compressed_timestamps_container = [];
            end
            dataPb.sensors = SpecTest.buildSensors(specInput, "compressed");
            metadata = SpecTest.buildMetadata(specInput);
            if ~isempty(metadata)
                dataPb.metadata = metadata;
            end
        end

        function metadata = buildMetadata(specInput)
            %BUILDMETADATA  Metadata described by a test input, or [].
            %   A version is given as it is or as an offset to the version
            %   that this library implements. The names are those of the
            %   proto file, which both forms of data accept.
            metadata = struct();
            if isfield(specInput, "timezone_offset_min")
                metadata.timezone_offset_min = specInput.timezone_offset_min;
            end
            implemented = pcore.specVersion();
            for name = ["pcore_version", "min_reader_version"]
                if isfield(specInput, name)
                    metadata.(name) = specInput.(name);
                elseif isfield(specInput, name + "_offset")
                    offset = specInput.(name + "_offset");
                    version = struct();
                    for part = ["major", "minor", "patch"]
                        version.(part) = double(implemented.(part)) + offset.(part);
                    end
                    metadata.(name) = version;
                end
            end
            if isempty(fieldnames(metadata))
                metadata = [];
            end
        end

        function sensors = buildSensors(specInput, form)
            %BUILDSENSORS  Cell array of sensors described by a test input.
            %   The short forms int_values and double_values each describe
            %   one sensor with a type that is valid and unique in the test.
            if isfield(specInput, "sensors")
                entries = SpecTest.toCell(specInput.sensors);
            else
                entries = cell(0, 1);
                if isfield(specInput, "int_values")
                    entries{end + 1, 1} = struct("int_values", {specInput.int_values}, ...
                        "photoplethysmograph", struct("color", "COLOR_GREEN"));
                end
                if isfield(specInput, "double_values")
                    entries{end + 1, 1} = struct("double_values", {specInput.double_values}, ...
                        "accelerometer", struct("type", "TYPE_X_COORDINATE"));
                end
            end

            nSensors = numel(entries);
            sensors = cell(nSensors, 1);
            for idxSensor = 1:nSensors
                entry = entries{idxSensor};
                sensor = struct();
                for typeName = ["photoplethysmograph", "accelerometer", "electrocardiogram"]
                    if isfield(entry, typeName)
                        sensor.(typeName) = entry.(typeName);
                    end
                end
                if isfield(entry, "int_values")
                    values = pcore.internal.json.toInt64(entry.int_values, "int_values");
                    containerName = "int_values_container";
                else
                    values = pcore.internal.json.toDouble(entry.double_values, "double_values");
                    containerName = "double_values_container";
                end
                if form == "compressed"
                    sensor.(containerName) = struct("values", values);
                else
                    sensor.values = values;
                end
                sensors{idxSensor} = sensor;
            end
        end

        function compressed = compressDoubles(values)
            %COMPRESSDOUBLES  Double values as pcore.compress stores them.
            nValues = numel(values);
            if nValues == 0
                compressed = zeros(0, 1);
                return
            end
            data = pcore.makeData((1:nValues)', pcore.ecgSensor(values));
            dataPb = pcore.compress(data);
            compressed = dataPb.sensors(1).double_values_container.values;
        end

        function values = decompressDoubles(compressed)
            %DECOMPRESSDOUBLES  Double values as pcore.decompress returns them.
            nValues = numel(compressed);
            if nValues == 0
                values = zeros(0, 1);
                return
            end
            dataPb = pcore.compress(pcore.makeData((1:nValues)', pcore.ecgSensor(zeros(nValues, 1))));
            dataPb.sensors(1).double_values_container.values = compressed;
            data = pcore.decompress(dataPb);
            values = data.sensors(1).values;
        end
    end
end
