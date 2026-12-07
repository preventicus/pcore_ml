classdef CompressionTest < PcoreTestCase
    %COMPRESSIONTEST  Tests of compression and validation beyond the specification.
    %
    %   The test cases of the pcore specification (see SpecTest) cannot cover
    %   non-finite doubles and the type checks of MATLAB inputs. The section
    %   search is vectorized here, so it is also compared with the algorithm
    %   as written in the specification.
    %
    %   All comparisons are exact, because pcore is a lossless format.

    properties (TestParameter)
        % Seeds of the random timelines.
        Seed = {1, 2, 3, 4, 5}
        NonFinite = struct("nan", NaN, "positiveInfinity", Inf, "negativeInfinity", -Inf)
    end

    methods (Test)
        function sectionStartsMatchSpecification(testCase, Seed) %#ok<naming.variable.casing> must match the name of the TestParameter property
            % Few different steps produce long sections, single sections and
            % gaps in all combinations.
            stream = RandStream("mt19937ar", Seed=Seed);
            stepsMs = int64(randi(stream, 3, 2000, 1));
            stepsMs(randi(stream, 2000, 40, 1)) = 1000;
            timestamps = cumsum(stepsMs);

            actual = pcore.internal.findSectionStarts(timestamps);

            testCase.verifyEqual(actual, CompressionTest.referenceSectionStarts(timestamps));
        end

        function roundTripRestoresData(testCase, Seed) %#ok<naming.variable.casing> must match the name of the TestParameter property
            stream = RandStream("mt19937ar", Seed=Seed);
            nTimestamps = 5000;
            stepsMs = int64(40 * ones(nTimestamps, 1));
            stepsMs(randi(stream, nTimestamps, 25, 1)) = int64(randi(stream, 5000, 25, 1));
            timestamps = int64(1675732789987) + cumsum(stepsMs);
            ppgValues = int64(randi(stream, [-70000, 70000], nTimestamps, 1));
            accValues = randn(stream, nTimestamps, 1);
            sensors = [pcore.ppgSensor(ppgValues, WavelengthNm=530, Channel=1); ...
                pcore.accSensor(accValues, "EUCLIDEAN_DIFFERENCES_NORM")];
            device = struct("name", "watch", "manufacturer", "maker", "id", "A1", ...
                "firmwareVersion", struct("major", 1, "minor", 3, "patch", 2));
            data = pcore.makeData(timestamps, sensors, TimezoneOffsetMin=-300, Device=device);

            restored = pcore.decompress(pcore.compress(data));

            testCase.verifyEqual(restored.timestamps, data.timestamps);
            testCase.verifyEqual(restored.sensors, data.sensors);
            testCase.verifyEqual(restored.metadata.timezoneOffsetMin, int32(-300));
            testCase.verifyEqual(restored.metadata.device, data.metadata.device);
            testCase.verifyEqual(restored.metadata.pcoreVersion, pcore.specVersion());
        end

        function optionAsCellDoesNotDropOtherOptions(testCase)
            % struct("field", {}) would create no struct at all and lose the offset.
            sensor = pcore.ecgSensor(int64([5; 6; 7]));

            data = pcore.makeData([1; 2; 3], sensor, TimezoneOffsetMin=60, Device={});
            ppg = pcore.ppgSensor(int64(1), Color={}, Channel=2);

            testCase.verifyEqual(data.metadata.timezoneOffsetMin, int32(60));
            testCase.verifyEqual(ppg.photoplethysmograph.channel, uint32(2));
        end

        function rejectsOptionAsCell(testCase)
            sensor = pcore.ecgSensor(int64([5; 6; 7]));
            devices = {struct("name", "a"), struct("name", "b")};

            testCase.verifyError(@() pcore.makeData([1; 2; 3], sensor, Device=devices), ...
                "pcore:validation:invalidData");
            testCase.verifyError(@() pcore.ppgSensor(int64(1), Color={"RED", "GREEN"}), ...
                "pcore:validation:wrongValue");
            testCase.verifyError(@() pcore.ppgSensor(int64(1), WavelengthNm={500, 600}), ...
                "pcore:validation:wrongValue");
            testCase.verifyError(@() pcore.accSensor(int64(1), "X_COORDINATE", Channel={1, 2}), ...
                "pcore:validation:wrongValue");
            testCase.verifyError(@() pcore.ecgSensor(int64(1), Channel={1, 2}), "pcore:validation:wrongValue");
        end

        function compressRejectsNonFiniteDouble(testCase, NonFinite) %#ok<naming.variable.casing> must match the name of the TestParameter property
            data = pcore.makeData([1; 2; 3], pcore.ecgSensor([0.5; NonFinite; 1.5]));

            testCase.verifyError(@() pcore.compress(data), "pcore:validation:wrongValue");
        end

        function decompressRejectsNonFiniteDouble(testCase, NonFinite) %#ok<naming.variable.casing> must match the name of the TestParameter property
            dataPb = pcore.compress(pcore.makeData([1; 2; 3], pcore.ecgSensor([0.5; 1; 1.5])));
            dataPb.sensors(1).double_values_container.values(2) = NonFinite;

            testCase.verifyError(@() pcore.decompress(dataPb), "pcore:validation:wrongValue");
        end

        function compressRejectsNegativeDeltaOverflow(testCase)
            values = [intmax("int64"); intmin("int64")];
            data = pcore.makeData([1; 2], pcore.ecgSensor(values));

            testCase.verifyError(@() pcore.compress(data), "pcore:validation:wrongValue");
        end

        function decompressRejectsNegativeSumOverflow(testCase)
            dataPb = pcore.compress(pcore.makeData([1; 2], pcore.ecgSensor(int64([0; 0]))));
            dataPb.sensors(1).int_values_container.values = [intmin("int64"); int64(-1)];

            testCase.verifyError(@() pcore.decompress(dataPb), "pcore:validation:wrongValue");
        end

        function limitsOfInt64SurviveRoundTrip(testCase)
            % Every difference between neighbors still fits into int64.
            values = [intmin("int64"); int64(-1); int64(0); intmax("int64"); int64(0)];
            data = pcore.makeData(1:5, pcore.ecgSensor(values));

            restored = pcore.decompress(pcore.compress(data));

            testCase.verifyEqual(restored.sensors(1).values, values);
        end

        function decompressRejectsTimestampBeyondInt64(testCase)
            dataPb = pcore.compress(pcore.makeData([1; 2], pcore.ecgSensor(int64([0; 0]))));
            dataPb.compressed_timestamps_container.first_unix_timestamp_ms = intmax("uint64");

            testCase.verifyError(@() pcore.decompress(dataPb), "pcore:validation:wrongValue");
        end

        function fractionalTimestampIsRejected(testCase)
            makeData = @() pcore.makeData([1; 2.5; 3], pcore.ecgSensor(int64([1; 2; 3])));

            testCase.verifyError(makeData, "pcore:validation:wrongValue");
        end

        function negativeChannelIsRejected(testCase)
            testCase.verifyError(@() pcore.ecgSensor(int64(1), Channel=-1), "pcore:validation:wrongValue");
        end

        function unknownColorIsRejected(testCase)
            testCase.verifyError(@() pcore.ppgSensor(int64(1), Color="PURPLE"), "pcore:validation:wrongValue");
        end

        function colorAndWavelengthTogetherAreRejected(testCase)
            makeSensor = @() pcore.ppgSensor(int64(1), Color="RED", WavelengthNm=660);

            testCase.verifyError(makeSensor, "pcore:validation:invalidData");
        end

        function twoSensorTypesAreRejected(testCase)
            sensor = pcore.ecgSensor(int64([1; 2]));
            sensor.accelerometer = struct("type", "X_COORDINATE", "channel", 0);
            data = struct("timestamps", [1; 2], "sensors", sensor);

            testCase.verifyError(@() pcore.compress(data), "pcore:validation:invalidData");
        end

        function datetimeTimestampsAreConverted(testCase)
            time = datetime(2023, 2, 7, 1, 19, 49.987, TimeZone="UTC") + milliseconds([0; 40; 80]);

            data = pcore.makeData(time, pcore.ecgSensor(int64([1; 2; 3])));

            testCase.verifyEqual(data.timestamps, int64(1675732789987) + int64([0; 40; 80]));
        end

        function valuesClassSelectsContainer(testCase)
            sensors = [pcore.ecgSensor(int16([1; 2]), Channel=1); pcore.ecgSensor(single([1; 2]), Channel=2)];

            dataPb = pcore.compress(pcore.makeData([1; 2], sensors));

            testCase.verifyClass(dataPb.sensors(1).int_values_container.values, "int64");
            testCase.verifyEmpty(dataPb.sensors(1).double_values_container);
            testCase.verifyClass(dataPb.sensors(2).double_values_container.values, "double");
            testCase.verifyEmpty(dataPb.sensors(2).int_values_container);
        end

        function validateAcceptsBothForms(testCase)
            data = pcore.makeData([1; 2; 4], pcore.ppgSensor(int64([5; 6; 7]), Color="BLUE"));
            dataPb = pcore.compress(data);

            pcore.validate(data);
            pcore.validate(dataPb);

            dataPb.compressed_timestamps_container.sections_sizes(1) = 3;
            testCase.verifyError(@() pcore.validate(dataPb), "pcore:validation:invalidData");
        end

        function inspectSummarizesBothForms(testCase)
            sensors = [pcore.ppgSensor(int64((1:6)'), Color="GREEN"); ...
                pcore.accSensor(int64((1:6)'), "Z_COORDINATE", Channel=2)];
            data = pcore.makeData([10; 20; 30; 40; 100; 200], sensors);

            for dataForm = {data, pcore.compress(data)}
                info = pcore.inspect(dataForm{1});

                testCase.verifyEqual(info.firstUnixTimestampMs, int64(10));
                testCase.verifyEqual(info.lastUnixTimestampMs, int64(200));
                testCase.verifyEqual(info.nSections, 2);
                testCase.verifyEqual(info.nElements, int64(6));
                testCase.verifyEqual(info.sensorNames, ["ppg_green_0"; "acc_z_2"]);
                testCase.verifyEqual(info.lastTime, datetime(1970, 1, 1, 0, 0, 0.2, TimeZone="UTC"));
            end
        end

        function specVersionMatchesPinnedTag(testCase)
            projectFolder = fileparts(fileparts(mfilename("fullpath")));
            tag = strip(string(fileread(fullfile(projectFolder, ".pcore-version"))));
            implemented = pcore.specVersion();

            testCase.verifyEqual("v" + implemented.major + "." + implemented.minor + "." + implemented.patch, tag);
        end
    end

    methods (Static)
        function idxStarts = referenceSectionStarts(timestamps)
            %REFERENCESECTIONSTARTS  FindSectionIndices as written in the specification.
            %   Returns one-based indices as double column.
            nTimestamps = numel(timestamps);
            idxStarts = zeros(nTimestamps, 1);
            idxStarts(1) = 1;
            nSections = 1;
            isNewSection = true;
            referenceMs = int64(0);
            for idxTimestamp = 2:nTimestamps
                durationMs = timestamps(idxTimestamp) - timestamps(idxTimestamp - 1);
                if isNewSection
                    referenceMs = durationMs;
                    isNewSection = false;
                end
                if durationMs ~= referenceMs
                    nSections = nSections + 1;
                    idxStarts(nSections) = idxTimestamp;
                    isNewSection = true;
                end
            end
            idxStarts = idxStarts(1:nSections);
        end
    end
end
