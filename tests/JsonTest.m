classdef JsonTest < matlab.unittest.TestCase
    %JSONTEST  Tests of the decompressed JSON form; CodecTest covers the compressed one.
    %
    %   The fixture dataWrite.pcore.json was written by the pcore library for
    %   TypeScript (pcore_ts, src/example/file) and belongs to the binary
    %   file dataWrite.pcore next to it.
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
            data = pcore.decompress(pcore.readJson(JsonTest.fixture("dataWrite.pcore.json")));

            testCase.verifyEqual(data.timestamps, int64([1:10, 20:10:90])');
            testCase.verifyEqual(data.metadata.timezoneOffsetMin, int32(300));
            testCase.verifyEqual(data.metadata.device.name, "deviceName");
            testCase.verifyEqual(data.metadata.device.firmwareVersion.patch, uint32(2));
            testCase.verifyNumElements(data.sensors, 4);
            testCase.verifyEqual(data.sensors(1).photoplethysmograph.wavelengthNm, uint32(400));
            testCase.verifyEqual(data.sensors(2).photoplethysmograph.color, "RED");
            testCase.verifyEqual(data.sensors(3).accelerometer.type, "X_COORDINATE");
            testCase.verifyClass(data.sensors(3).values, "int64");
            testCase.verifyEqual(data.sensors(4).accelerometer.type, "EUCLIDEAN_DIFFERENCES_NORM");
            testCase.verifyEqual(data.sensors(4).values(1:3), [1.2; 2.4; 3]);
        end

        function fixtureCompressesToSectionsOfBinaryFile(testCase)
            % The expected sections are those stored in dataWrite.pcore.
            dataPb = pcore.readJson(JsonTest.fixture("dataWrite.pcore.json"));

            container = dataPb.compressed_timestamps_container;

            testCase.verifyEqual(container.first_unix_timestamp_ms, uint64(1));
            testCase.verifyEqual(container.outer_sections_durations_ms, uint32([0; 19]));
            testCase.verifyEqual(container.inner_sections_durations_ms, uint32([1; 10]));
            testCase.verifyEqual(container.sections_sizes, uint32([10; 8]));
        end

        function writesSameContentAsTypeScriptLibrary(testCase)
            % The binary file keeps the version 2.1.0 of the fixture; reading
            % the JSON file would compress it with the version of this library.
            file = JsonTest.fixture("dataWrite.pcore.json");
            dataPb = pcore.read(JsonTest.fixture("dataWrite.pcore"));

            written = jsondecode(pcore.toJson(dataPb));

            testCase.verifyEqual(written, jsondecode(fileread(file)));
        end

        function roundTripKeepsEveryBit(testCase)
            intValues = [int64(-9007199254740993); int64(9007199254740993); int64(0); intmax("int64")];
            doubleValues = [0.1; 1 / 3; 1e300; -2.5e-7];
            sensors = [pcore.ppgSensor(intValues, Color="GREEN", Channel=3); ...
                pcore.accSensor(doubleValues, "Y_COORDINATE")];
            data = pcore.makeData(9007199254740993 + int64([0; 1; 2; 4e9]), sensors, TimezoneOffsetMin=60, ...
                Device=struct("name", "a ""quoted"" name 12345678901234567890"));

            compact = pcore.fromJson(pcore.toJson(data));
            pretty = pcore.fromJson(pcore.toJson(data, PrettyPrint=true));

            testCase.verifyEqual(compact, pcore.compress(data));
            testCase.verifyEqual(pretty, pcore.compress(data));
            testCase.verifyEqual(pcore.decompress(compact).sensors(1).values, intValues);
            testCase.verifyEqual(pcore.decompress(compact).sensors(2).values, doubleValues);
        end

        function writesAndReadsFile(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            folder = testCase.applyFixture(TemporaryFolderFixture);
            file = fullfile(folder.Folder, "data.pcore.json");
            data = pcore.makeData([1; 2; 3], pcore.ecgSensor(int64([5; 6; 7]), Channel=4));

            pcore.writeJson(data, file, PrettyPrint=true);

            testCase.verifyEqual(pcore.readJson(file), pcore.compress(data));
        end

        function writesSensorWithoutType(testCase)
            % Data of a file written before the sensor types were required.
            data = struct("timestamps", int64([1; 2]), "sensors", struct("values", int64([3; 4])));

            written = jsondecode(pcore.toJson(data));

            testCase.verifyEqual(written, jsondecode( ...
                "{""timestamps"":[1,2],""sensors"":[{""valuesType"":""intValuesContainer"",""values"":[3,4]}]}"));
        end

        function rejectsSensorWithoutType(testCase)
            text = "{""timestamps"":[1,2],""sensors"":[{""valuesType"":""intValuesContainer"",""values"":[3,4]}]}";

            testCase.verifyError(@() pcore.fromJson(text), "pcore:validation:invalidData");
        end

        function missingChannelCountsAsZero(testCase)
            text = "{""timestamps"":[1],""sensors"":[{""valuesType"":""doubleValuesContainer"",""values"":[0.5]," ...
                + """electrocardiogram"":{}}]}";

            dataPb = pcore.fromJson(text);

            testCase.verifyEqual(dataPb.sensors(1).double_values_container.values, 0.5);
            testCase.verifyEqual(dataPb.sensors(1).electrocardiogram.channel, uint32(0));
        end

        function rejectsIntegerBeyondInt64(testCase)
            text = "{""timestamps"":[1],""sensors"":[{""valuesType"":""intValuesContainer""," ...
                + """values"":[9223372036854775808],""electrocardiogram"":{""channel"":1}}]}";

            testCase.verifyError(@() pcore.fromJson(text), "pcore:validation:wrongValue");
        end

        function rejectsUnknownValuesType(testCase)
            text = "{""timestamps"":[1],""sensors"":[{""valuesType"":""floatValuesContainer"",""values"":[1]}]}";

            testCase.verifyError(@() pcore.fromJson(text), "pcore:validation:invalidData");
        end

        function rejectsNonFiniteDouble(testCase)
            data = pcore.makeData([1; 2], pcore.ecgSensor([1; NaN]));

            testCase.verifyError(@() pcore.toJson(data), "pcore:validation:wrongValue");
        end
    end

    methods (Static)
        function file = fixture(name)
            %FIXTURE  Full name of a file in the folder fixtures.
            file = fullfile(fileparts(mfilename("fullpath")), "fixtures", name);
        end
    end
end
