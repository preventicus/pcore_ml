classdef JsonTest < PcoreTestCase
    %JSONTEST  Tests of the decompressed JSON form; CodecTest covers the compressed one.
    %
    %   The fixture dataWrite.pcore.json was written by the pcore library for
    %   TypeScript (pcore_ts, src/example/file) and belongs to the binary
    %   file dataWrite.pcore next to it.
    %
    %   All comparisons are exact, because pcore is a lossless format.

    properties (TestParameter)
        % Text that the strict reading of JSON does not take as the name GREEN.
        InexactName = {"color_green", "COLOR_GREEN", "green", " GREEN ", "Green", "PURPLE", "1"}

        % Decompressed JSON with a value of the wrong JSON type.
        MalformedJson = struct( ...
            "notJson", "{""timestamps"": nothing}", ...
            "noObject", "[1,2]", ...
            "timestampsNumber", replace(JsonTest.withSensorType("""electrocardiogram"":{}"), "[1,2]", "5"), ...
            "timestampsMissing", "{""sensors"":[]}", ...
            "timestampsNull", replace(JsonTest.withSensorType("""electrocardiogram"":{}"), "[1,2]", "null"), ...
            "timestampsText", replace(JsonTest.withSensorType("""electrocardiogram"":{}"), "[1,2]", "[""1"",2]"), ...
            "timestampsNullElement", replace(JsonTest.withSensorType("""electrocardiogram"":{}"), "[1,2]", "[1,null]"), ...
            "timestampsObject", replace(JsonTest.withSensorType("""electrocardiogram"":{}"), "[1,2]", "[1,{}]"), ...
            "valuesNumber", replace(JsonTest.withSensorType("""electrocardiogram"":{}"), "[3,4]", "3"), ...
            "valuesText", replace(JsonTest.withSensorType("""electrocardiogram"":{}"), "[3,4]", "[""3"",""4""]"), ...
            "valuesBoolean", replace(JsonTest.withSensorType("""electrocardiogram"":{}"), "[3,4]", "[3,true]"), ...
            "valuesTypeNumber", replace(JsonTest.withSensorType("""electrocardiogram"":{}"), ...
            """intValuesContainer""", "1"), ...
            "sensorsNull", "{""timestamps"":[1],""sensors"":null}", ...
            "sensorsObject", "{""timestamps"":[1],""sensors"":{}}", ...
            "sensorNumber", "{""timestamps"":[1],""sensors"":[1]}", ...
            "metadataNull", JsonTest.withMetadata("null"), ...
            "metadataList", JsonTest.withMetadata("[]"), ...
            "offsetText", JsonTest.withMetadata("{""timezoneOffsetMin"":""abc""}"), ...
            "offsetFraction", JsonTest.withMetadata("{""timezoneOffsetMin"":1.5}"), ...
            "versionFraction", JsonTest.withMetadata("{""pcoreVersion"":{""major"":2.5}}"), ...
            "deviceIdNumber", JsonTest.withMetadata("{""device"":{""id"":5}}"), ...
            "wavelengthText", JsonTest.withSensorType("""photoplethysmograph"":{""wavelengthNm"":""500""}"), ...
            "wavelengthNull", JsonTest.withSensorType("""photoplethysmograph"":{""wavelengthNm"":null}"), ...
            "channelText", JsonTest.withSensorType("""electrocardiogram"":{""channel"":""1""}"), ...
            "colorBoolean", JsonTest.withSensorType("""photoplethysmograph"":{""color"":true}"), ...
            "colorAndWavelength", JsonTest.withSensorType( ...
            """photoplethysmograph"":{""color"":""GREEN"",""wavelengthNm"":500}"), ...
            "typeList", JsonTest.withSensorType("""accelerometer"":{""type"":[1]}"), ...
            "sensorTypeNull", JsonTest.withSensorType("""electrocardiogram"":null"), ...
            "twoSensorTypes", JsonTest.withSensorType("""electrocardiogram"":{},""accelerometer"":{""type"":1}"))

        % Decompressed JSON with a number of the right JSON type that is not allowed.
        WrongNumberJson = struct( ...
            "timestampFraction", replace(JsonTest.withSensorType("""electrocardiogram"":{}"), "[1,2]", "[1,2.5]"), ...
            "timestampBeyondInt64", replace(JsonTest.withSensorType("""electrocardiogram"":{}"), ...
            "[1,2]", "[1,9223372036854775808]"), ...
            "timestampHuge", replace(JsonTest.withSensorType("""electrocardiogram"":{}"), "[1,2]", "[1,1e30]"), ...
            "valueFraction", replace(JsonTest.withSensorType("""electrocardiogram"":{}"), "[3,4]", "[3,0.5]"), ...
            "doubleBeyondRange", replace(replace(JsonTest.withSensorType("""electrocardiogram"":{}"), ...
            "[3,4]", "[3,1e400]"), "intValues", "doubleValues"), ...
            "channelFraction", JsonTest.withSensorType("""electrocardiogram"":{""channel"":1.5}"), ...
            "channelNegative", JsonTest.withSensorType("""electrocardiogram"":{""channel"":-1}"), ...
            "wavelengthFraction", JsonTest.withSensorType("""photoplethysmograph"":{""wavelengthNm"":500.5}"), ...
            "colorFraction", JsonTest.withSensorType("""photoplethysmograph"":{""color"":1.5}"), ...
            "colorWithoutName", JsonTest.withSensorType("""photoplethysmograph"":{""color"":99}"), ...
            "typeMissing", JsonTest.withSensorType("""accelerometer"":{}"))

        % JSON whose value 4711 must not appear in the message of the error.
        QuotedValueJson = struct( ...
            "offset", JsonTest.withMetadata("{""timezoneOffsetMin"":4711}"), ...
            "offsetText", JsonTest.withMetadata("{""timezoneOffsetMin"":""x4711""}"), ...
            "deviceId", JsonTest.withMetadata("{""device"":{""id"":4711}}"), ...
            "wavelength", JsonTest.withSensorType("""photoplethysmograph"":{""wavelengthNm"":4711}"), ...
            "channel", JsonTest.withSensorType("""electrocardiogram"":{""channel"":4711}"), ...
            "color", JsonTest.withSensorType("""photoplethysmograph"":{""color"":""x4711""}"), ...
            "valuesType", replace(JsonTest.withSensorType("""electrocardiogram"":{}"), "intValuesContainer", "x4711"), ...
            "integer", replace(JsonTest.withSensorType("""electrocardiogram"":{}"), "[3,4]", "[3,47119223372036854775808]"), ...
            "notJson", "{""timestamps"": x4711}", ...
            "compressed", "{""compressedTimestampsContainer"":{""firstUnixTimestampMs"":""x4711""}}", ...
            "compressedDevice", "{""compressedTimestampsContainer"":{},""metadata"":{""device"":{""id"":4711}}}")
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
            % 2^53 + 1 is the first integer that a double cannot hold. It is
            % formed in int64, because a literal would be rounded to 2^53.
            beyondDouble = int64(9007199254740992) + 1;
            intValues = [-beyondDouble; beyondDouble; int64(0); intmax("int64")];
            doubleValues = [0.1; 1 / 3; 1e300; -2.5e-7];
            sensors = [pcore.ppgSensor(intValues, Color="GREEN", Channel=3); ...
                pcore.accSensor(doubleValues, "Y_COORDINATE")];
            data = pcore.makeData(beyondDouble + int64([0; 1; 2; 4e9]), sensors, TimezoneOffsetMin=60, ...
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

        function writesEnumWithoutNameAsNumber(testCase)
            % The other libraries read text only as a name, so "99" would be unknown.
            data = pcore.makeData([1; 2], pcore.accSensor(int64([3; 4]), 99, Channel=2));

            text = pcore.toJson(data);

            testCase.verifySubstring(text, """accelerometer"":{""type"":99,""channel"":2}");
            testCase.verifyEqual(pcore.fromJson(text), pcore.compress(data));
            testCase.verifyEqual(pcore.fromJson(text).sensors(1).accelerometer.type, int32(99));
        end

        function writesKnownEnumAsName(testCase)
            sensors = [pcore.ppgSensor(int64([3; 4]), Color="GREEN"); pcore.accSensor(int64([3; 4]), "X_COORDINATE")];

            text = pcore.toJson(pcore.makeData([1; 2], sensors));

            testCase.verifySubstring(text, """color"":""GREEN""");
            testCase.verifySubstring(text, """type"":""X_COORDINATE""");
        end

        function rejectsTextOfNumberAsEnum(testCase)
            text = JsonTest.withSensorType("""accelerometer"":{""type"":""99"",""channel"":2}");

            testCase.verifyError(@() pcore.fromJson(text), "pcore:validation:wrongValue");
        end

        function readsOnlyExactEnumNames(testCase, InexactName) %#ok<naming.variable.casing> must match the name of the TestParameter property
            exact = JsonTest.withSensorType("""photoplethysmograph"":{""color"":""GREEN""}");
            inexact = JsonTest.withSensorType("""photoplethysmograph"":{""color"":""" + InexactName + """}");

            testCase.verifyEqual(pcore.fromJson(exact).sensors(1).photoplethysmograph.color, int32(1));
            testCase.verifyError(@() pcore.fromJson(inexact), "pcore:validation:wrongValue");
        end

        function structsStillAcceptBothEnumSpellings(testCase)
            % The strict reading only applies to JSON text.
            sensor = pcore.ppgSensor(int64([3; 4]), Color="color_green");

            dataPb = pcore.compress(pcore.makeData([1; 2], sensor));

            testCase.verifyEqual(dataPb.sensors(1).photoplethysmograph.color, int32(1));
        end

        function unknownEnumNameIsReportedByRules(testCase)
            % As in the other libraries, the unknown name counts as unspecified
            % and is rejected by rule 12, so rule 9 (no sensor type) comes first.
            text = "{""timestamps"":[1],""sensors"":[" ...
                + "{""valuesType"":""intValuesContainer"",""values"":[3]," ...
                + """photoplethysmograph"":{""color"":""PURPLE""}}," ...
                + "{""valuesType"":""intValuesContainer"",""values"":[4]}]}";

            testCase.verifyError(@() pcore.fromJson(text), "pcore:validation:invalidData");
        end

        function rejectsWrongJsonType(testCase, MalformedJson) %#ok<naming.variable.casing> must match the name of the TestParameter property
            testCase.verifyError(@() pcore.fromJson(MalformedJson), "pcore:validation:invalidData");
        end

        function rejectsNumberThatIsNoValidInteger(testCase, WrongNumberJson) %#ok<naming.variable.casing> must match the name of the TestParameter property
            testCase.verifyError(@() pcore.fromJson(WrongNumberJson), "pcore:validation:wrongValue");
        end

        function readsNumbersInEveryJsonNotation(testCase)
            text = "{""timestamps"":[1e3, 2000.0 ,\n3000],""sensors"":[{""valuesType"":""intValuesContainer""," ...
                + """values"":[-0,1E2,9223372036854775807],""electrocardiogram"":{""channel"":1e0}}]}";

            data = pcore.decompress(pcore.fromJson(compose(text)));

            testCase.verifyEqual(data.timestamps, int64([1000; 2000; 3000]));
            testCase.verifyEqual(data.sensors(1).values, [int64(0); int64(100); intmax("int64")]);
            testCase.verifyEqual(data.sensors(1).electrocardiogram.channel, uint32(1));
        end

        function missingMetadataIsAllowed(testCase)
            dataPb = pcore.fromJson(JsonTest.withSensorType("""electrocardiogram"":{}"));

            testCase.verifyEqual(dataPb.metadata.timezone_offset_min, int32(0));
        end

        function readsMetadataAsProtobufJson(testCase)
            % Both spellings of a name and null for "not set", as protobuf JSON allows.
            text = JsonTest.withMetadata("{""timezone_offset_min"":60,""device"":{""name"":""a"",""id"":null}," ...
                + """unknownKey"":[1,{}]}");

            dataPb = pcore.fromJson(text);

            testCase.verifyEqual(dataPb.metadata.timezone_offset_min, int32(60));
            testCase.verifyEqual(dataPb.metadata.device.name, "a");
            testCase.verifyEqual(dataPb.metadata.device.id, "");
        end

        function versionRuleComesBeforeValues(testCase)
            text = replace(JsonTest.withMetadata("{""pcoreVersion"":{""major"":3}}"), "[1,2]", "[1,2.5]");

            testCase.verifyError(@() pcore.fromJson(text), "pcore:validation:unsupportedVersion");
        end

        function messagesDoNotQuoteValues(testCase, QuotedValueJson) %#ok<naming.variable.casing> must match the name of the TestParameter property
            % Messages end up in logs; the data is health data and device ids.
            message = "";
            try
                pcore.fromJson(QuotedValueJson);
            catch cause
                message = string(cause.message);
            end

            testCase.verifyNotEqual(message, "");
            testCase.verifyFalse(contains(message, "4711"), message);
        end

        function writesJsonFileLikeBinaryFile(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            folder = testCase.applyFixture(TemporaryFolderFixture);
            file = fullfile(folder.Folder, "data.pcore.json");
            data = pcore.makeData([1; 2; 3], pcore.ecgSensor(int64([5; 6; 7])));
            pcore.writeJson(data, file, PrettyPrint=true);

            pcore.writeJson(data, file);

            testCase.verifyEqual(string(fileread(file)), pcore.toJson(data) + newline);
            testCase.verifyEqual(string({dir(folder.Folder).name}), [".", "..", "data.pcore.json"]);
            testCase.verifyError(@() pcore.writeJson(data, fullfile(folder.Folder, "missing", "a.json")), ...
                "pcore:file:cannotWrite");
        end

        function keepsTextThatLooksLikePlaceholder(testCase)
            % toJson marks the places of the number arrays with placeholders.
            data = pcore.makeData([1; 2], pcore.ecgSensor([0.1; 1 / 3]), ...
                Device=struct("name", "@pcore-array-0@"));

            text = pcore.toJson(data);

            testCase.verifySubstring(text, """name"":""@pcore-array-0@""");
            testCase.verifySubstring(text, """timestamps"":[1,2]");
            testCase.verifyEqual(pcore.fromJson(text), pcore.compress(data));
        end

        function rejectsNonFiniteDouble(testCase)
            data = pcore.makeData([1; 2], pcore.ecgSensor([1; NaN]));

            testCase.verifyError(@() pcore.toJson(data), "pcore:validation:wrongValue");
        end
    end

    methods (Static)
        function text = withSensorType(sensorType)
            %WITHSENSORTYPE  Decompressed JSON of one sensor with the given member for its type.
            text = "{""timestamps"":[1,2],""sensors"":[{""valuesType"":""intValuesContainer"",""values"":[3,4]," ...
                + sensorType + "}]}";
        end

        function text = withMetadata(metadata)
            %WITHMETADATA  Decompressed JSON of one ECG sensor with the given metadata.
            text = "{""metadata"":" + metadata + ",""timestamps"":[1,2],""sensors"":[" ...
                + "{""valuesType"":""intValuesContainer"",""values"":[3,4],""electrocardiogram"":{}}]}";
        end
    end
end
