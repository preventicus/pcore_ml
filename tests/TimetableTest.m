classdef TimetableTest < matlab.unittest.TestCase
    %TIMETABLETEST  Tests of the conversion between pcore data and timetables.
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
        function hasOneVariablePerSensor(testCase)
            data = TimetableTest.exampleData();

            sensorTable = pcore.toTimetable(data);

            testCase.verifyEqual(string(sensorTable.Properties.VariableNames), ...
                ["ppg_green_0", "ppg_530nm_1", "acc_x_0", "acc_norm_0", "ecg_2"]);
            testCase.verifyEqual(sensorTable.ppg_green_0, data.sensors(1).values);
            testCase.verifyClass(sensorTable.acc_norm_0, "double");
            testCase.verifyEqual(sensorTable.Properties.RowTimes(1), ...
                datetime(2023, 2, 7, 1, 19, 49.987, TimeZone="UTC"));
            testCase.verifyEqual(string(sensorTable.Properties.RowTimes.TimeZone), "UTC");
        end

        function roundTripRestoresData(testCase)
            data = TimetableTest.exampleData();

            restored = pcore.fromTimetable(pcore.toTimetable(data));

            testCase.verifyEqual(restored, data);
        end

        function recordingTimeZoneKeepsPointsInTime(testCase)
            data = TimetableTest.exampleData();

            sensorTable = pcore.toTimetable(data, TimeZone="recording");

            testCase.verifyEqual(string(sensorTable.Properties.RowTimes.TimeZone), "-05:30");
            testCase.verifyEqual(pcore.fromTimetable(sensorTable), data);
        end

        function sensorTypesSurviveRenamedVariables(testCase)
            data = TimetableTest.exampleData();
            sensorTable = pcore.toTimetable(data);
            sensorTable = renamevars(sensorTable, "ecg_2", "leadTwo");

            restored = pcore.fromTimetable(sensorTable);

            testCase.verifyEqual(restored.sensors, data.sensors);
        end

        function derivesSensorTypesFromNames(testCase)
            time = datetime(2024, 1, 1, 0, 0, 0) + milliseconds([0; 40; 80]);
            sensorTable = timetable(int64([1; 2; 3]), [0.5; 0.6; 0.7], int16([7; 8; 9]), int64([4; 5; 6]), ...
                RowTimes=time, VariableNames=["ppg_660nm_2", "acc_norm_1", "ecg_0", "other"]);

            data = pcore.fromTimetable(sensorTable, TimezoneOffsetMin=120);

            % Row times without time zone count as UTC.
            testCase.verifyEqual(data.timestamps, int64(1704067200000) + int64([0; 40; 80]));
            testCase.verifyEqual(data.metadata.timezoneOffsetMin, int32(120));
            testCase.verifyEqual(data.sensors(1).photoplethysmograph.wavelengthNm, uint32(660));
            testCase.verifyEqual(data.sensors(1).photoplethysmograph.channel, uint32(2));
            testCase.verifyEqual(data.sensors(2).accelerometer.type, "EUCLIDEAN_DIFFERENCES_NORM");
            testCase.verifyEqual(data.sensors(2).accelerometer.channel, uint32(1));
            testCase.verifyEqual(data.sensors(3).electrocardiogram.channel, uint32(0));
            testCase.verifyEqual(data.sensors(3).values, int64([7; 8; 9]));
            testCase.verifyEmpty(data.sensors(4).photoplethysmograph);
            testCase.verifyEmpty(data.sensors(4).accelerometer);
            testCase.verifyEmpty(data.sensors(4).electrocardiogram);
        end

        function rejectsRowTimesBetweenMilliseconds(testCase)
            time = datetime(2024, 1, 1, 0, 0, 0, TimeZone="UTC") + milliseconds([0; 40.5]);
            sensorTable = timetable(int64([1; 2]), RowTimes=time, VariableNames="ecg_0");

            testCase.verifyError(@() pcore.fromTimetable(sensorTable), "pcore:validation:wrongValue");
        end

        function rejectsDurationRowTimes(testCase)
            sensorTable = timetable(int64([1; 2]), RowTimes=seconds([0; 1]), VariableNames="ecg_0");

            testCase.verifyError(@() pcore.fromTimetable(sensorTable), "pcore:validation:invalidData");
        end

        function rejectsSensorWithWrongLength(testCase)
            data = TimetableTest.exampleData();
            data.sensors(2).values(end) = [];

            testCase.verifyError(@() pcore.toTimetable(data), "pcore:validation:invalidData");
        end
    end

    methods (Static)
        function data = exampleData()
            %EXAMPLEDATA  Decompressed data with all sensor types and metadata.
            timestamps = int64(1675732789987) + int64([0; 40; 80; 200]);
            sensors = [ ...
                pcore.ppgSensor(int64([38763; 38771; 38780; 38793]), Color="GREEN"); ...
                pcore.ppgSensor(int64([100; 101; 99; 98]), WavelengthNm=530, Channel=1); ...
                pcore.accSensor(int64([-909; -908; -915; -916]), "X_COORDINATE"); ...
                pcore.accSensor([3.2; 8.7; 400.8; 43.8], "EUCLIDEAN_DIFFERENCES_NORM"); ...
                pcore.ecgSensor(int64([87; 50; -21; 14]), Channel=2)];
            device = struct("name", "watch", "manufacturer", "maker", "id", "A1", ...
                "firmwareVersion", struct("major", 1, "minor", 3, "patch", 2));
            data = pcore.makeData(timestamps, sensors, TimezoneOffsetMin=-330, Device=device);
        end
    end
end
