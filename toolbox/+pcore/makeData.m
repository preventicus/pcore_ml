function data = makeData(timestamps, sensors, opts)
    %MAKEDATA  Create decompressed pcore data from timestamps and sensors.
    %
    %   data = pcore.makeData(timestamps, sensors) returns the struct that
    %   pcore.compress, pcore.toJson and pcore.toTimetable expect. TIMESTAMPS
    %   are Unix timestamps in milliseconds (UTC) or datetime values on a
    %   millisecond grid: a datetime value that is more than one microsecond
    %   away from a whole millisecond throws pcore:validation:wrongValue,
    %   smaller deviations, as datetime arithmetic produces them, are rounded.
    %   datetime values without time zone count as UTC. SENSORS
    %   is a struct array or a cell array of sensors created with
    %   pcore.ppgSensor, pcore.accSensor or pcore.ecgSensor. Every sensor needs
    %   one value per timestamp.
    %
    %   data = pcore.makeData(___, Name=Value) sets metadata:
    %     TimezoneOffsetMin  offset of the local time of the recording to UTC
    %                        in minutes, e.g. 60 for UTC+01:00 (default 0)
    %     Device             struct with name, manufacturer, id and
    %                        firmwareVersion (struct with major, minor, patch);
    %                        all fields are optional
    %
    %   The rules of the pcore specification are checked by pcore.compress, not
    %   here.
    %
    %   Example
    %     timestamps = datetime(2023, 2, 7, 1, 19, 50, TimeZone="UTC") + milliseconds(0:40:80)';
    %     ppg = pcore.ppgSensor(int64([38763; 38771; 38780]), Color="GREEN");
    %     ecg = pcore.ecgSensor([0.1; 0.2; 0.3], Channel=1);
    %     data = pcore.makeData(timestamps, [ppg; ecg], TimezoneOffsetMin=60);
    %
    %   See also pcore.ppgSensor, pcore.accSensor, pcore.ecgSensor, pcore.compress.

    arguments
        timestamps
        sensors
        opts.TimezoneOffsetMin (1,1) {mustBeNumeric} = 0
        opts.Device = []
    end

    import pcore.internal.metadataOut
    import pcore.internal.normalizeData
    import pcore.internal.sensorsOut

    raw = struct();
    % The fields are assigned one by one: struct("field", value) would create
    % a struct array, or none at all, for a value that is a cell array.
    raw.metadata = struct();
    raw.metadata.timezoneOffsetMin = opts.TimezoneOffsetMin;
    raw.metadata.device = opts.Device;
    raw.timestamps = timestamps;
    raw.sensors = sensors;
    normalized = normalizeData(raw);

    data = struct();
    data.metadata = metadataOut(normalized.metadata);
    data.timestamps = normalized.timestamps;
    data.sensors = sensorsOut(normalized.sensors);
end
