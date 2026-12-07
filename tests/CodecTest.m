classdef CodecTest < PcoreTestCase
    %CODECTEST  Tests of binary *.pcore files and of the compressed JSON form.
    %
    %   The fixture dataWrite.pcore was written by the pcore library for
    %   TypeScript (pcore_ts, src/example/file); dataWrite.pcore.json next to
    %   it holds the same data in the decompressed JSON form.
    %
    %   All comparisons are exact, because pcore is a lossless format.

    properties (TestParameter)
        % Accelerometer types that have no name in this version.
        UnnamedType = {99, -1, double(intmin("int32"))}
    end

    methods (Test)
        function readsFileOfTypeScriptLibrary(testCase)
            dataPb = pcore.read(CodecTest.fixture("dataWrite.pcore"));

            expected = CodecTest.withVersionsOfFixture(pcore.readJson(CodecTest.fixture("dataWrite.pcore.json")));
            testCase.verifyEqual(dataPb, expected);
        end

        function writesSameBytesAsTypeScriptLibrary(testCase)
            % pcore.encode only writes data of the version of this library,
            % so the generated class encodes the data of version 2.1.0.
            dataPb = CodecTest.withVersionsOfFixture(pcore.readJson(CodecTest.fixture("dataWrite.pcore.json")));

            bytes = pcore.pb.Data.encode(dataPb);

            testCase.verifyEqual(bytes, CodecTest.fixtureBytes());
        end

        function readsDataMessageAsStruct(testCase)
            dataPb = pcore.read(CodecTest.fixture("dataWrite.pcore"));

            container = dataPb.compressed_timestamps_container;
            testCase.verifyEqual(container.first_unix_timestamp_ms, uint64(1));
            testCase.verifyEqual(container.sections_sizes, uint32([10; 8]));
            testCase.verifyEqual(dataPb.sensors(2).photoplethysmograph.color, int32(2));
            testCase.verifyEqual(pcore.pb.Data.encode(dataPb), CodecTest.fixtureBytes());
        end

        function compressReturnsStructOfDecode(testCase)
            dataPb = pcore.compress(CodecTest.exampleData());

            decoded = pcore.decode(pcore.encode(dataPb));

            testCase.verifyEqual(decoded, dataPb);
        end

        function roundTripKeepsEveryBit(testCase)
            data = CodecTest.exampleData();

            decoded = pcore.decompress(pcore.decode(pcore.encode(pcore.compress(data))));

            testCase.verifyEqual(decoded.timestamps, data.timestamps);
            testCase.verifyEqual(decoded.sensors(1).values, data.sensors(1).values);
            testCase.verifyEqual(decoded.sensors(2).values, data.sensors(2).values);
        end

        function writesAndReadsFile(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            folder = testCase.applyFixture(TemporaryFolderFixture);
            file = fullfile(folder.Folder, "data.pcore");
            data = CodecTest.exampleData();

            pcore.write(pcore.compress(data), file);
            pcore.write(pcore.compress(data), file);

            testCase.verifyEqual(pcore.read(file), pcore.compress(data));
            testCase.verifyEqual(string({dir(folder.Folder).name}), [".", "..", "data.pcore"]);
        end

        function existingFileKeepsPermissions(testCase)
            % A new file would have neither of the two permissions set here.
            import matlab.unittest.fixtures.TemporaryFolderFixture
            testCase.assumeTrue(isunix, "Permissions of users only exist on Linux and macOS.");
            folder = testCase.applyFixture(TemporaryFolderFixture);
            file = fullfile(folder.Folder, "data.pcore");
            dataPb = pcore.compress(CodecTest.exampleData());
            pcore.write(dataPb, file);
            CodecTest.setPermission(file, "+x", "u");
            CodecTest.setPermission(file, "+w", "g");

            pcore.write(dataPb, file);
            pcore.writeJson(dataPb, file);

            attributes = CodecTest.permissionsOf(file);
            testCase.verifyTrue(logical(attributes.UserExecute));
            testCase.verifyTrue(logical(attributes.GroupWrite));
            testCase.verifyEqual(string({dir(folder.Folder).name}), [".", "..", "data.pcore"]);
        end

        function replacesReadOnlyFile(testCase)
            % As when renaming in the other libraries, the folder decides.
            import matlab.unittest.fixtures.TemporaryFolderFixture
            testCase.assumeTrue(isunix, "Permissions of users only exist on Linux and macOS.");
            folder = testCase.applyFixture(TemporaryFolderFixture);
            file = fullfile(folder.Folder, "data.pcore");
            dataPb = pcore.compress(CodecTest.exampleData());
            pcore.writeJson(dataPb, file);
            CodecTest.setPermission(file, "-w", "u");
            testCase.addTeardown(@() CodecTest.setPermission(file, "+w", "u"));

            pcore.write(dataPb, file);

            attributes = CodecTest.permissionsOf(file);
            testCase.verifyFalse(logical(attributes.UserWrite));
            testCase.verifyEqual(pcore.read(file), dataPb);
            testCase.verifyEqual(string({dir(folder.Folder).name}), [".", "..", "data.pcore"]);
        end

        function writesIntoTargetOfSymbolicLink(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            testCase.assumeTrue(isunix, "Creating a symbolic link needs special rights on Windows.");
            testCase.assumeFalse(isMATLABReleaseOlderThan("R2024b"), "Symbolic links need R2024b.");
            folder = testCase.applyFixture(TemporaryFolderFixture);
            file = fullfile(folder.Folder, "data.pcore");
            link = fullfile(folder.Folder, "link.pcore");
            dataPb = pcore.compress(CodecTest.exampleData());
            pcore.writeJson(dataPb, file);
            createSymbolicLink(link, file);

            pcore.write(dataPb, link);

            testCase.verifyTrue(isSymbolicLink(link));
            testCase.verifyFalse(isSymbolicLink(file));
            testCase.verifyEqual(pcore.read(file), dataPb);
            testCase.verifyEqual(string({dir(folder.Folder).name}), [".", "..", "data.pcore", "link.pcore"]);
        end

        function reportsFileThatCannotBeWritten(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            folder = testCase.applyFixture(TemporaryFolderFixture);
            file = fullfile(folder.Folder, "missing", "data.pcore");
            dataPb = pcore.compress(CodecTest.exampleData());

            testCase.verifyError(@() pcore.write(dataPb, file), "pcore:file:cannotWrite");
        end

        function rejectsFolderAsFile(testCase)
            % Without the check, the data would land in a file inside of the folder.
            import matlab.unittest.fixtures.TemporaryFolderFixture
            folder = testCase.applyFixture(TemporaryFolderFixture);
            target = fullfile(folder.Folder, "results");
            mkdir(target);
            dataPb = pcore.compress(CodecTest.exampleData());

            testCase.verifyError(@() pcore.write(dataPb, target), "pcore:file:cannotWrite");
            testCase.verifyError(@() pcore.writeJson(dataPb, target), "pcore:file:cannotWrite");
            testCase.verifyEqual(string({dir(target).name}), [".", ".."]);
            testCase.verifyEqual(string({dir(folder.Folder).name}), [".", "..", "results"]);
        end

        function handlesEnumNumberWithoutName(testCase, UnnamedType) %#ok<naming.variable.casing> must match the name of the TestParameter property
            % As in pcore_ts and pcore_cpp, only TYPE_UNSPECIFIED is rejected:
            % a number of a newer version is valid, also a negative one.
            dataPb = pcore.compress(pcore.makeData([1; 2; 3], pcore.accSensor(int64([5; 6; 7]), "X_COORDINATE")));
            dataPb.sensors(1).accelerometer.type = int32(UnnamedType);

            data = pcore.decompress(dataPb);
            text = pcore.toJson(dataPb);

            testCase.verifyEqual(pcore.inspect(dataPb).sensorNames, "acc_type" + UnnamedType + "_0");
            testCase.verifySubstring(text, """type"":" + UnnamedType + ",");
            testCase.verifyEqual(pcore.fromJson(text).sensors(1).accelerometer.type, int32(UnnamedType));
            testCase.verifyEqual(pcore.decode(pcore.encode(dataPb)).sensors(1).accelerometer.type, int32(UnnamedType));
            testCase.verifyEqual(pcore.fromTimetable(pcore.toTimetable(data)), data);
        end

        function reportsFileThatCannotBeRead(testCase)
            % The binary and the JSON file report it with the same identifier.
            import matlab.unittest.fixtures.TemporaryFolderFixture
            folder = testCase.applyFixture(TemporaryFolderFixture);
            missing = fullfile(folder.Folder, "missing.pcore");

            testCase.verifyError(@() pcore.read(missing), "pcore:file:cannotRead");
            testCase.verifyError(@() pcore.readJson(missing), "pcore:file:cannotRead");
            testCase.verifyError(@() pcore.read(folder.Folder), "pcore:file:cannotRead");
            testCase.verifyError(@() pcore.readJson(folder.Folder), "pcore:file:cannotRead");
        end

        function readsJsonFileWithByteOrderMark(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            folder = testCase.applyFixture(TemporaryFolderFixture);
            file = fullfile(folder.Folder, "data.pcore.json");
            dataPb = pcore.compress(CodecTest.exampleData());
            bytes = [uint8([239 187 191]), unicode2native(pcore.toJson(dataPb), "UTF-8")];
            fileId = fopen(file, "w");
            fwrite(fileId, bytes, "uint8");
            fclose(fileId);

            testCase.verifyEqual(pcore.readJson(file), dataPb);
            testCase.verifyError(@() pcore.readJson(file, MaxSizeInBytes=10), "pcore:validation:invalidData");
        end

        function firstTimestampBeyondInt64FollowsRules(testCase)
            % The limit of int64 is checked after rule 7, so the version rule
            % and rule 1 report their own error first.
            beyond = pcore.compress(CodecTest.exampleData());
            beyond.compressed_timestamps_container.first_unix_timestamp_ms = intmax("uint64");
            newer = beyond;
            newer.metadata.min_reader_version = CodecTest.versionMessage([3, 0, 0]);
            withoutSensors = beyond;
            withoutSensors.sensors = withoutSensors.sensors([]);

            testCase.verifyError(@() pcore.decompress(beyond), "pcore:validation:wrongValue");
            testCase.verifyError(@() pcore.decode(pcore.pb.Data.encode(beyond)), "pcore:validation:wrongValue");
            testCase.verifyError(@() pcore.decompress(newer), "pcore:validation:unsupportedVersion");
            testCase.verifyError(@() pcore.decompress(withoutSensors), "pcore:validation:invalidData");
        end

        function inspectsFirstTimestampBeyondInt64(testCase)
            % pcore.inspect is for looking at data that the validation rejects.
            beyond = pcore.compress(CodecTest.exampleData());
            beyond.compressed_timestamps_container.first_unix_timestamp_ms = intmax("uint64");

            info = pcore.inspect(pcore.decode(pcore.pb.Data.encode(beyond), Validate=false));

            testCase.verifyEqual(info.firstUnixTimestampMs, intmax("int64"));
            testCase.verifyEqual(info.lastUnixTimestampMs, intmax("int64"));
            % No release has a datetime for it; older ones throw when asked.
            testCase.verifyTrue(isnat(info.firstTime));
            testCase.verifyTrue(isnat(info.lastTime));
            testCase.verifyEqual(info.nElements, int64(4));
        end

        function readsLastTimestampAtLimitOfInt64(testCase)
            % pcore_cpp reads it as well; one millisecond more does not fit.
            timestamps = intmax("int64") - int64([2; 1; 0]);
            dataPb = pcore.compress(pcore.makeData(timestamps, pcore.ecgSensor(int64([1; 2; 3]))));
            beyond = dataPb;
            beyond.compressed_timestamps_container.inner_sections_durations_ms = uint32(2);

            testCase.verifyEqual(pcore.decompress(pcore.decode(pcore.encode(dataPb))).timestamps, timestamps);
            testCase.verifyError(@() pcore.decompress(beyond), "pcore:validation:wrongValue");
        end

        function messagesDoNotQuoteValues(testCase)
            % Messages end up in logs; the data is health data and device ids.
            data = CodecTest.exampleData();
            withOffset = pcore.makeData(data.timestamps, data.sensors, TimezoneOffsetMin=4711);
            withChannel = pcore.makeData([1; 2], pcore.ecgSensor(int64([1; 2]), Channel=4711));
            withWavelength = pcore.makeData([1; 2], pcore.ppgSensor(int64([1; 2]), WavelengthNm=4711));
            withColor = struct("timestamps", [1; 2], "sensors", ...
                struct("values", int64([1; 2]), "photoplethysmograph", struct("color", "x4711")));

            for candidate = {withOffset, withChannel, withWavelength, withColor}
                message = "";
                try
                    pcore.compress(candidate{1});
                catch cause
                    message = string(cause.message);
                end
                testCase.verifyNotEqual(message, "");
                testCase.verifyFalse(contains(message, "4711"), message);
            end
        end

        function acceptsLowerCamelCaseNames(testCase)
            dataPb = struct();
            dataPb.compressedTimestampsContainer = struct("firstUnixTimestampMs", 1000, ...
                "outerSectionsDurationsMs", 0, "innerSectionsDurationsMs", 10, "sectionsSizes", 2);
            dataPb.sensors = struct("intValuesContainer", struct("values", [5; 2]), ...
                "electrocardiogram", struct("channel", 1));

            data = pcore.decompress(pcore.decode(pcore.encode(dataPb)));

            testCase.verifyEqual(data.timestamps, int64([1000; 1010]));
            testCase.verifyEqual(data.sensors(1).values, int64([5; 7]));
            testCase.verifyEqual(data.sensors(1).electrocardiogram.channel, uint32(1));
        end

        function rejectsDecompressedDataWhenWriting(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            folder = testCase.applyFixture(TemporaryFolderFixture);
            file = fullfile(folder.Folder, "data.pcore");
            data = CodecTest.exampleData();

            testCase.verifyError(@() pcore.encode(data), "pcore:validation:invalidData");
            testCase.verifyError(@() pcore.write(data, file), "pcore:validation:invalidData");
            testCase.verifyError(@() pcore.toJson(data, Form="compressed"), "pcore:validation:invalidData");
            testCase.verifyError(@() pcore.writeJson(data, file, Form="compressed"), "pcore:validation:invalidData");
            testCase.verifyFalse(isfile(file));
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
        end

        function readsInvalidDataWithoutValidation(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            folder = testCase.applyFixture(TemporaryFolderFixture);
            file = fullfile(folder.Folder, "invalid.pcore");
            dataPb = pcore.compress(CodecTest.exampleData());
            dataPb.metadata.timezone_offset_min = int32(900);
            bytes = pcore.pb.Data.encode(dataPb);
            fileId = fopen(file, "w");
            fwrite(fileId, bytes, "uint8");
            fclose(fileId);

            testCase.verifyError(@() pcore.read(file), "pcore:validation:wrongValue");
            testCase.verifyEqual(pcore.read(file, Validate=false), dataPb);
            testCase.verifyEqual(pcore.decode(bytes, Validate=false), dataPb);
        end

        function rejectsInputBeyondMaxSize(testCase)
            file = CodecTest.fixture("dataWrite.pcore");
            jsonFile = CodecTest.fixture("dataWrite.pcore.json");
            bytes = CodecTest.fixtureBytes();
            nBytes = numel(bytes);
            text = "{""timestamps"":[1],""sensors"":[{""valuesType"":""intValuesContainer""," ...
                + """values"":[1],""electrocardiogram"":{""channel"":1}}],""ä"":0}";

            testCase.verifyEqual(pcore.read(file, MaxSizeInBytes=nBytes), pcore.decode(bytes, MaxSizeInBytes=nBytes));
            testCase.verifyError(@() pcore.read(file, MaxSizeInBytes=nBytes - 1), "pcore:validation:invalidData");
            testCase.verifyError(@() pcore.decode(bytes, MaxSizeInBytes=nBytes - 1), "pcore:validation:invalidData");
            testCase.verifyError(@() pcore.readJson(jsonFile, MaxSizeInBytes=100), "pcore:validation:invalidData");
            % The limit counts the bytes of UTF-8, in which "ä" takes two.
            testCase.verifyError(@() pcore.fromJson(text, MaxSizeInBytes=strlength(text)), ...
                "pcore:validation:invalidData");
            testCase.verifyClass(pcore.fromJson(text, MaxSizeInBytes=strlength(text) + 1), "struct");
        end

        function writesCompressedJsonOfSpecification(testCase)
            % The example of the JSON representation in the pcore specification.
            data = pcore.makeData([1000; 1010], pcore.ecgSensor(int64([5; 7]), Channel=1));

            written = jsondecode(pcore.toJson(pcore.compress(data), Form="compressed"));

            testCase.verifyEqual(written.sensors, struct( ...
                "intValuesContainer", struct("values", {{'5'; '2'}}), ...
                "electrocardiogram", struct("channel", 1)));
            testCase.verifyEqual(written.compressedTimestampsContainer.firstUnixTimestampMs, '1000');
        end

        function compressedJsonRoundTripKeepsEveryBit(testCase)
            data = CodecTest.exampleData();
            expected = pcore.compress(data);

            compact = pcore.fromJson(pcore.toJson(pcore.compress(data), Form="compressed"));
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

            data = pcore.decompress(pcore.fromJson(text));

            testCase.verifyEqual(data.timestamps, int64([1000; 1010]));
            testCase.verifyEqual(data.sensors(1).values, int64([5; 7]));
            testCase.verifyEqual(data.sensors(1).photoplethysmograph.color, "GREEN");
        end

        function convertsBetweenJsonForms(testCase)
            data = CodecTest.exampleData();
            dataPb = pcore.compress(data);

            fromDecompressed = pcore.fromJson(pcore.toJson(data));
            fromCompressed = pcore.fromJson(pcore.toJson(dataPb, Form="compressed"));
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

            pcore.writeJson(pcore.compress(data), file, Form="compressed", PrettyPrint=true);

            testCase.verifyEqual(pcore.readJson(file), pcore.compress(data));
        end

        function writesVersionsOfSpecification(testCase)
            data = CodecTest.exampleData();
            data.metadata.pcoreVersion = struct("major", 2, "minor", 0, "patch", 7);
            data.metadata.minReaderVersion = struct("major", 2, "minor", 0, "patch", 7);

            dataPb = pcore.compress(data);

            testCase.verifyEqual(dataPb.metadata.pcore_version, CodecTest.versionMessage(pcore.specVersion()));
            testCase.verifyEqual(dataPb.metadata.min_reader_version, CodecTest.versionMessage([2 1 0]));
            testCase.verifyEqual(pcore.decode(pcore.encode(dataPb)), dataPb);
            restored = pcore.decompress(pcore.fromJson(pcore.toJson(pcore.decompress(dataPb))));
            testCase.verifyEqual(restored.metadata.minReaderVersion, pcore.internal.minReaderVersion());
        end

        function rejectsDataThatNeedsNewerVersion(testCase)
            implemented = pcore.specVersion();
            newerVersions = [implemented.major + 1, 0, 0; implemented.major, implemented.minor + 1, 0];
            for idxVersion = 1:height(newerVersions)
                newer = pcore.compress(CodecTest.exampleData());
                newer.metadata.pcore_version = CodecTest.versionMessage(newerVersions(idxVersion, :));
                newer.metadata.min_reader_version = newer.metadata.pcore_version;
                bytes = pcore.pb.Data.encode(newer);
                text = pcore.pb.Data.toJson(newer);

                testCase.verifyError(@() pcore.decode(bytes), "pcore:validation:unsupportedVersion");
                testCase.verifyError(@() pcore.fromJson(text), "pcore:validation:unsupportedVersion");
                testCase.verifyError(@() pcore.encode(newer), "pcore:validation:unsupportedVersion");
                testCase.verifyError(@() pcore.decompress(newer), "pcore:validation:unsupportedVersion");
                testCase.verifyError(@() pcore.validate(newer), "pcore:validation:unsupportedVersion");
                testCase.verifyEqual(pcore.decode(bytes, Validate=false), newer);
            end
        end

        function readsNewerDataThatNeedsOlderReader(testCase)
            % Data of the next minor version that this version can still read.
            import matlab.unittest.fixtures.TemporaryFolderFixture
            folder = testCase.applyFixture(TemporaryFolderFixture);
            file = fullfile(folder.Folder, "newer.pcore");
            implemented = pcore.specVersion();
            newer = pcore.compress(CodecTest.exampleData());
            newer.metadata.pcore_version = CodecTest.versionMessage([implemented.major, implemented.minor + 1, 0]);
            newer.metadata.min_reader_version = CodecTest.versionMessage(implemented);
            bytes = pcore.pb.Data.encode(newer);

            testCase.verifyEqual(pcore.decode(bytes), newer);
            testCase.verifyError(@() pcore.encode(newer), "pcore:validation:unsupportedVersion");
            testCase.verifyError(@() pcore.write(newer, file), "pcore:validation:unsupportedVersion");
            testCase.verifyFalse(isfile(file));
            shown = pcore.fromJson(pcore.toJson(newer, Form="compressed"));
            testCase.verifyEqual(shown, newer);
            data = pcore.decompress(newer);
            testCase.verifyEqual(data.metadata.pcoreVersion, rmfield(newer.metadata.pcore_version, "unknownFields"));
            testCase.verifyError(@() pcore.compress(data), "pcore:validation:unsupportedVersion");
            testCase.verifyError(@() pcore.fromJson(pcore.toJson(data)), "pcore:validation:unsupportedVersion");
        end

        function versionRuleComesBeforeOtherRules(testCase)
            implemented = pcore.specVersion();
            newer = pcore.compress(CodecTest.exampleData());
            newer.metadata.min_reader_version = CodecTest.versionMessage([implemented.major, implemented.minor + 1, 0]);
            newer.metadata.timezone_offset_min = int32(900);
            newer.sensors = newer.sensors([]);

            testCase.verifyError(@() pcore.decompress(newer), "pcore:validation:unsupportedVersion");
        end

        function readsDataOfOlderVersions(testCase)
            % Without version, 0.0.0, 2.0.0 and the minor version before this
            % one; files written before version 2.2.0 have no
            % min_reader_version. They are read and shown as they are, and
            % saved as data of this version.
            implemented = pcore.specVersion();
            versions = {[], [0 0 0], [2 0 0], [implemented.major, implemented.minor - 1, 9]};
            for idxVersion = 1:numel(versions)
                older = pcore.compress(CodecTest.exampleData());
                older.metadata.min_reader_version = [];
                older.metadata.pcore_version = [];
                if ~isempty(versions{idxVersion})
                    older.metadata.pcore_version = CodecTest.versionMessage(versions{idxVersion});
                end
                bytes = pcore.pb.Data.encode(older);

                testCase.verifyEqual(pcore.decode(bytes), older);
                testCase.verifyEqual(pcore.fromJson(pcore.toJson(older, Form="compressed")), older);
                testCase.verifyClass(pcore.toJson(older), "string");
                saved = pcore.decode(pcore.encode(older));
                testCase.verifyEqual(saved, pcore.compress(pcore.decompress(older)));
                testCase.verifyEqual(saved.metadata.pcore_version, CodecTest.versionMessage(implemented));
                testCase.verifyEqual(saved.metadata.min_reader_version, CodecTest.versionMessage([2 1 0]));
            end
        end

        function writesOwnVersionWhateverDataClaims(testCase)
            % Only data that this library compressed itself is written, so
            % the writing functions compress again.
            implemented = pcore.specVersion();
            expected = pcore.compress(CodecTest.exampleData());
            dataPb = expected;
            dataPb.metadata.pcore_version = ...
                CodecTest.versionMessage([implemented.major, implemented.minor, implemented.patch + 5]);
            dataPb.metadata.min_reader_version = CodecTest.versionMessage([2 0 0]);

            testCase.verifyEqual(pcore.decode(pcore.encode(dataPb)), expected);
        end

        function writingAppliesRulesForCompressing(testCase)
            % Two sensors with the same identification may be read, as in
            % files written before the channel fields existed, but not saved.
            dataPb = pcore.compress(CodecTest.exampleData());
            dataPb.sensors(2) = dataPb.sensors(1);

            testCase.verifyClass(pcore.decompress(dataPb), "struct");
            testCase.verifyClass(pcore.toJson(dataPb, Form="compressed"), "string");
            testCase.verifyError(@() pcore.encode(dataPb), "pcore:validation:invalidData");
        end

        function rejectsOtherMajorVersions(testCase)
            versions = [1 9 9; 0 1 0];
            for idxVersion = 1:height(versions)
                other = pcore.compress(CodecTest.exampleData());
                other.metadata.min_reader_version = [];
                other.metadata.pcore_version = CodecTest.versionMessage(versions(idxVersion, :));

                testCase.verifyError(@() pcore.decompress(other), "pcore:validation:unsupportedVersion");
            end
        end

        function setMinReaderVersionZeroCountsAsSet(testCase)
            % 0.0.0 counts as 2.0.0 and hides the newer pcore_version.
            implemented = pcore.specVersion();
            dataPb = pcore.compress(CodecTest.exampleData());
            dataPb.metadata.pcore_version = CodecTest.versionMessage([implemented.major, implemented.minor + 1, 0]);
            dataPb.metadata.min_reader_version = CodecTest.versionMessage([0 0 0]);

            testCase.verifyEqual(pcore.decode(pcore.pb.Data.encode(dataPb)), dataPb);
        end

        function readsButDoesNotWriteUnknownFields(testCase)
            % Field 100 with the varint 1, as a newer pcore.proto could add it,
            % at the end of the Data message and of its metadata.
            unknownBytes = uint8([160 6 1]);
            dataPb = pcore.compress(CodecTest.exampleData());
            withUnknown = dataPb;
            withUnknown.unknownFields = unknownBytes;
            withUnknown.metadata.unknownFields = unknownBytes;
            withUnknown.sensors(end).unknownFields = unknownBytes;
            bytes = pcore.pb.Data.encode(withUnknown);

            decoded = pcore.decode(bytes);

            testCase.verifyEqual(decoded, withUnknown);
            testCase.verifyEqual(pcore.decode(pcore.encode(decoded)), dataPb);
        end

        function dropsUnknownFieldsWhenCompressingAgain(testCase)
            dataPb = pcore.compress(CodecTest.exampleData());
            withUnknown = dataPb;
            withUnknown.unknownFields = uint8([160 6 1]);

            testCase.verifyEqual(pcore.compress(pcore.decompress(withUnknown)), dataPb);
        end

        function ignoresUnknownKeysOfCompressedJson(testCase)
            dataPb = pcore.compress(CodecTest.exampleData());
            text = pcore.toJson(dataPb, Form="compressed");
            text = "{""futureField"":{""nested"":[1,2]}," + extractAfter(text, 1);

            testCase.verifyEqual(pcore.fromJson(text), dataPb);
        end

        function rejectsInvalidCompressedJson(testCase)
            unknownField = "{""compressedTimestampsContainer"":{""firstTimestamp"":""1""},""sensors"":[]}";
            noSensor = "{""compressedTimestampsContainer"":{""firstUnixTimestampMs"":""1""},""sensors"":[]}";

            testCase.verifyError(@() pcore.fromJson(unknownField), "pcore:validation:invalidData");
            testCase.verifyError(@() pcore.fromJson(noSensor), "pcore:validation:invalidData");
        end
    end

    methods (Static)
        function setPermission(file, attribute, users)
            %SETPERMISSION  Change a permission of a file for the given users.
            fileattrib(file, attribute, users); %#ok<FILEATTRIB> filePermissions needs R2025a
        end

        function attributes = permissionsOf(file)
            %PERMISSIONSOF  Permissions of a file as fileattrib returns them.
            [~, attributes] = fileattrib(file); %#ok<FILEATTRIB> filePermissions needs R2025a
        end

        function dataPb = withVersionsOfFixture(dataPb)
            %WITHVERSIONSOFFIXTURE  Data with the versions of the fixture files.
            %   The TypeScript library wrote them for version 2.1.0, which
            %   has no min_reader_version. Reading the decompressed JSON
            %   compresses it, which sets the versions of this library.
            dataPb.metadata.pcore_version = CodecTest.versionMessage([2 1 0]);
            dataPb.metadata.min_reader_version = [];
        end

        function message = versionMessage(numbers)
            %VERSIONMESSAGE  Version message of [major minor patch] or of a version struct.
            if isstruct(numbers)
                numbers = [numbers.major, numbers.minor, numbers.patch];
            end
            message = pcore.pb.Version.new();
            message.major = uint32(numbers(1));
            message.minor = uint32(numbers(2));
            message.patch = uint32(numbers(3));
        end

        function bytes = fixtureBytes()
            %FIXTUREBYTES  Content of the file written by the TypeScript library.
            fileId = fopen(CodecTest.fixture("dataWrite.pcore"), "r");
            closeFile = onCleanup(@() fclose(fileId));
            bytes = fread(fileId, [1 Inf], "*uint8");
        end

        function data = exampleData()
            %EXAMPLEDATA  Data with integers beyond 2^53, a gap and metadata.
            % 2^53 + 1 is the first integer that a double cannot hold. It is
            % formed in int64, because a literal would be rounded to 2^53.
            beyondDouble = int64(9007199254740992) + 1;
            intValues = [-beyondDouble; beyondDouble; int64(0); intmax("int64")];
            doubleValues = [0.1; 1 / 3; 1e300; -2.5e-7];
            sensors = [pcore.ppgSensor(intValues, WavelengthNm=530, Channel=3); ...
                pcore.accSensor(doubleValues, "Y_COORDINATE")];
            timestamps = beyondDouble + int64([0; 1; 2; 4000000]);
            data = pcore.makeData(timestamps, sensors, TimezoneOffsetMin=-300, ...
                Device=struct("name", "a ""quoted"" näme", "firmwareVersion", struct("major", 1)));
        end
    end
end
