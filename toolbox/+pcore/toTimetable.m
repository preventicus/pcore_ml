function sensorTable = toTimetable(data, opts)
    %TOTIMETABLE  Convert decompressed pcore data to a timetable.
    %
    %   sensorTable = pcore.toTimetable(data) returns a timetable with one row
    %   per timestamp and one variable per sensor. The row times are datetime
    %   values in UTC with millisecond precision. The variables are named after
    %   the sensor type and channel, e.g. ppg_green_0, ppg_530nm_1, acc_x_0,
    %   acc_norm_0 or ecg_2; a sensor without sensor type is named sensor_<n>.
    %
    %   sensorTable = pcore.toTimetable(data, TimeZone=timeZone) displays the
    %   row times in another time zone, e.g. "Europe/Berlin". "recording" uses
    %   the timezone offset of the metadata. The points in time stay the same.
    %
    %   The sensor types and the metadata are stored in the custom properties
    %   PcoreSensor and PcoreMetadata, so that pcore.fromTimetable can restore
    %   the data without loss, even if the variables are renamed.
    %
    %   DATA is decompressed data, see pcore.decompress and pcore.makeData.
    %
    %   See also pcore.fromTimetable, pcore.decompress.

    arguments
        data (1,1) struct
        opts.TimeZone (1,1) string = "UTC"
    end

    import pcore.internal.metadataOut
    import pcore.internal.normalizeData
    import pcore.internal.sensorName
    import pcore.internal.sensorsOut
    import pcore.internal.throwInvalidData

    normalized = normalizeData(data);
    nTimestamps = numel(normalized.timestamps);
    nSensors = numel(normalized.sensors);

    time = datetime(normalized.timestamps, ConvertFrom="epochtime", TicksPerSecond=1000, ...
        TimeZone="UTC", Format="yyyy-MM-dd HH:mm:ss.SSS");
    if opts.TimeZone == "recording"
        offsetMin = 0;
        if ~isempty(normalized.metadata)
            offsetMin = double(normalized.metadata.timezone_offset_min);
        end
        time.TimeZone = compose("%+03d:%02d", fix(offsetMin / 60), abs(rem(offsetMin, 60)));
    else
        time.TimeZone = opts.TimeZone;
    end

    names = strings(1, nSensors);
    values = cell(1, nSensors);
    for idxSensor = 1:nSensors
        sensor = normalized.sensors(idxSensor);
        if numel(sensor.values) ~= nTimestamps
            throwInvalidData("Sensor %d has %d values, but there are %d timestamps.", ...
                idxSensor, numel(sensor.values), nTimestamps);
        end
        names(idxSensor) = sensorName(sensor, idxSensor);
        values{idxSensor} = sensor.values;
    end
    names = matlab.lang.makeUniqueStrings(names);

    sensorTable = timetable(values{:}, RowTimes=time, VariableNames=names);
    sensorTable = addprop(sensorTable, ["PcoreSensor", "PcoreMetadata"], ["variable", "table"]);
    if nSensors > 0
        % One struct per variable that holds only the sensor type fields.
        sensorTable.Properties.CustomProperties.PcoreSensor = ...
            num2cell(rmfield(sensorsOut(normalized.sensors), "values"))';
    end
    sensorTable.Properties.CustomProperties.PcoreMetadata = metadataOut(normalized.metadata);
end
