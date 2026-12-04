classdef CodecTest < matlab.unittest.TestCase
    %CODECTEST  Tests of binary *.pcore files and of the compressed JSON form.
    %
    %   The fixture dataWrite.pcore was written by the pcore library for
    %   TypeScript (pcore_ts, src/example/file); dataWrite.pcore.json next to
    %   it holds the same data in the decompressed JSON form.
    %
    %   All comparisons are exact, because pcore is a lossless format.

    methods (TestClassSetup)
        function addToolboxToPath(testCase)
            import matlab.unittest.fixtures.PathFixture
            projectFolder = fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(PathFixture(fullfile(projectFolder, "toolbox")));
        end
    end

    methods (Test)
        function readsFileOfTypeScriptLibrary(testCase)
            data = pcore.read(CodecTest.fixture("dataWrite.pcore"));

            testCase.verifyEqual(data, pcore.readJson(CodecTest.fixture("dataWrite.pcore.json")));
        end

        function writesSameBytesAsTypeScriptLibrary(testCase)
            data = pcore.readJson(CodecTest.fixture("dataWrite.pcore.json"));

            bytes = pcore.encode(data);

            testCase.verifyEqual(bytes, CodecTest.fixtureBytes());
        end

        function readsCompressedForm(testCase)
            dataPb = pcore.read(CodecTest.fixture("dataWrite.pcore"), Form="compressed");

            container = dataPb.compressed_timestamps_container;
            testCase.verifyEqual(container.first_unix_timestamp_ms, uint64(1));
            testCase.verifyEqual(container.sections_sizes, uint32([10; 8]));
            testCase.verifyEqual(dataPb.sensors(2).photoplethysmograph.color, int32(2));
            testCase.verifyEqual(pcore.encode(dataPb), CodecTest.fixtureBytes());
        end

        function compressReturnsStructOfDecode(testCase)
            dataPb = pcore.compress(CodecTest.exampleData());

            decoded = pcore.decode(pcore.encode(dataPb), Form="compressed");

            testCase.verifyEqual(decoded, dataPb);
        end

        function roundTripKeepsEveryBit(testCase)
            data = CodecTest.exampleData();

            decoded = pcore.decode(pcore.encode(data));

            testCase.verifyEqual(decoded, pcore.decompress(pcore.compress(data)));
            testCase.verifyEqual(decoded.timestamps, data.timestamps);
            testCase.verifyEqual(decoded.sensors(1).values, data.sensors(1).values);
            testCase.verifyEqual(decoded.sensors(2).values, data.sensors(2).values);
        end

        function writesAndReadsFile(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            folder = testCase.applyFixture(TemporaryFolderFixture);
            file = fullfile(folder.Folder, "data.pcore");
            data = CodecTest.exampleData();

            pcore.write(data, file);
            pcore.write(pcore.compress(data), file);

            testCase.verifyEqual(pcore.read(file), pcore.decompress(pcore.compress(data)));
            testCase.verifyEqual(string({dir(folder.Folder).name}), [".", "..", "data.pcore"]);
        end

        function acceptsLowerCamelCaseNames(testCase)
            dataPb = struct();
            dataPb.compressedTimestampsContainer = struct("firstUnixTimestampMs", 1000, ...
                "outerSectionsDurationsMs", 0, "innerSectionsDurationsMs", 10, "sectionsSizes", 2);
            dataPb.sensors = struct("intValuesContainer", struct("values", [5; 2]), ...
                "electrocardiogram", struct("channel", 1));

            data = pcore.decode(pcore.encode(dataPb));

            testCase.verifyEqual(data.timestamps, int64([1000; 1010]));
            testCase.verifyEqual(data.sensors(1).values, int64([5; 7]));
            testCase.verifyEqual(data.sensors(1).electrocardiogram.channel, uint32(1));
        end

        function rejectsTruncatedBytes(testCase)
            bytes = CodecTest.fixtureBytes();

            testCase.verifyError(@() pcore.decode(bytes(1:end - 3)), "pcore:validation:invalidData");
        end

        function rejectsEmptyBytes(testCase)
            testCase.verifyError(@() pcore.decode(zeros(1, 0, "uint8")), "pcore:validation:invalidData");
        end

        function rejectsInvalidDataWhenWriting(testCase)
            dataPb = pcore.compress(CodecTest.exampleData());
            dataPb.metadata.timezone_offset_min = int32(900);

            testCase.verifyError(@() pcore.encode(dataPb), "pcore:validation:wrongValue");
        end

        function rejectsInvalidDataWhenReading(testCase)
            dataPb = pcore.compress(CodecTest.exampleData());
            dataPb.metadata.timezone_offset_min = int32(900);
            bytes = pcore.pb.Data.encode(dataPb);

            testCase.verifyError(@() pcore.decode(bytes), "pcore:validation:wrongValue");
            testCase.verifyError(@() pcore.decode(bytes, Form="compressed"), "pcore:validation:wrongValue");
        end

        function writesCompressedJsonOfSpecification(testCase)
            % The example of the JSON representation in the pcore specification.
            data = pcore.makeData([1000; 1010], pcore.ecgSensor(int64([5; 7]), Channel=1));

            written = jsondecode(pcore.toJson(data, Form="compressed"));

            testCase.verifyEqual(written.sensors, struct( ...
                "intValuesContainer", struct("values", {{'5'; '2'}}), ...
                "electrocardiogram", struct("channel", 1)));
            testCase.verifyEqual(written.compressedTimestampsContainer.firstUnixTimestampMs, '1000');
        end

        function compressedJsonRoundTripKeepsEveryBit(testCase)
            data = CodecTest.exampleData();
            expected = pcore.decompress(pcore.compress(data));

            compact = pcore.fromJson(pcore.toJson(data, Form="compressed"));
            pretty = pcore.fromJson(pcore.toJson(pcore.compress(data), Form="compressed", PrettyPrint=true));

            testCase.verifyEqual(compact, expected);
            testCase.verifyEqual(pretty, expected);
        end

        function readsAlternativesOfProtobufJson(testCase)
            % Numbers instead of strings and of enum names, and the field
            % names of the proto file, as the specification demands.
            text = "{""compressed_timestamps_container"":{""first_unix_timestamp_ms"":1000," ...
                + """outer_sections_durations_ms"":[0],""inner_sections_durations_ms"":[10]," ...
                + """sections_sizes"":[2]},""sensors"":[{""int_values_container"":{""values"":[5,""2""]}," ...
                + """photoplethysmograph"":{""color"":1}}]}";

            data = pcore.fromJson(text);

            testCase.verifyEqual(data.timestamps, int64([1000; 1010]));
            testCase.verifyEqual(data.sensors(1).values, int64([5; 7]));
            testCase.verifyEqual(data.sensors(1).photoplethysmograph.color, "GREEN");
        end

        function convertsBetweenJsonForms(testCase)
            data = CodecTest.exampleData();
            dataPb = pcore.compress(data);

            fromDecompressed = pcore.fromJson(pcore.toJson(data), Form="compressed");
            fromCompressed = pcore.fromJson(pcore.toJson(dataPb, Form="compressed"), Form="compressed");
            decompressedText = pcore.toJson(dataPb);

            testCase.verifyEqual(fromDecompressed, dataPb);
            testCase.verifyEqual(fromCompressed, dataPb);
            testCase.verifyEqual(decompressedText, pcore.toJson(pcore.decompress(dataPb)));
        end

        function writesAndReadsCompressedJsonFile(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            folder = testCase.applyFixture(TemporaryFolderFixture);
            file = fullfile(folder.Folder, "data.json");
            data = CodecTest.exampleData();

            pcore.writeJson(data, file, Form="compressed", PrettyPrint=true);

            testCase.verifyEqual(pcore.readJson(file, Form="compressed"), pcore.compress(data));
        end

        function rejectsInvalidCompressedJson(testCase)
            unknownField = "{""compressedTimestampsContainer"":{""firstTimestamp"":""1""},""sensors"":[]}";
            noSensor = "{""compressedTimestampsContainer"":{""firstUnixTimestampMs"":""1""},""sensors"":[]}";

            testCase.verifyError(@() pcore.fromJson(unknownField), "pcore:validation:invalidData");
            testCase.verifyError(@() pcore.fromJson(noSensor), "pcore:validation:invalidData");
        end
    end

    methods (Static)
        function file = fixture(name)
            %FIXTURE  Full name of a file in the folder fixtures.
            file = fullfile(fileparts(mfilename("fullpath")), "fixtures", name);
        end

        function bytes = fixtureBytes()
            %FIXTUREBYTES  Content of the file written by the TypeScript library.
            fileId = fopen(CodecTest.fixture("dataWrite.pcore"), "r");
            closeFile = onCleanup(@() fclose(fileId));
            bytes = fread(fileId, [1 Inf], "*uint8");
        end

        function data = exampleData()
            %EXAMPLEDATA  Data with integers beyond 2^53, a gap and metadata.
            intValues = [int64(-9007199254740993); int64(9007199254740993); int64(0); intmax("int64")];
            doubleValues = [0.1; 1 / 3; 1e300; -2.5e-7];
            sensors = [pcore.ppgSensor(intValues, WavelengthNm=530, Channel=3); ...
                pcore.accSensor(doubleValues, "Y_COORDINATE")];
            data = pcore.makeData([9007199254740993; 9007199254740994; 9007199254740995; 9007199258740993], sensors, TimezoneOffsetMin=-300, ...
                Device=struct("name", "a ""quoted"" näme", "firmwareVersion", struct("major", 1)));
        end
    end
end
