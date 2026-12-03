function data = fromTimetable(sensorTable, opts)
    %FROMTIMETABLE  Convert a timetable to decompressed pcore data.
    %
    %   data = pcore.fromTimetable(sensorTable) returns decompressed data for
    %   pcore.compress and pcore.toJson. The row times must be datetime values
    %   on a millisecond grid; row times without time zone count as UTC. Every
    %   variable must be a numeric column and becomes one sensor.
    %
    %   The sensor type of a variable is taken from the custom property
    %   PcoreSensor that pcore.toTimetable sets. Without it, the type is derived
    %   from the variable name: ppg_<red|green|blue>_<channel>,
    %   ppg_<wavelength>nm_<channel>, acc_<x|y|z|norm>_<channel> or
    %   ecg_<channel>. Other variables become sensors without sensor type, which
    %   pcore.compress rejects.
    %
    %   data = pcore.fromTimetable(sensorTable, Name=Value) sets metadata that
    %   replaces the custom property PcoreMetadata:
    %     TimezoneOffsetMin  offset of the local time of the recording to UTC
    %                        in minutes
    %     Device             struct with name, manufacturer, id and firmwareVersion
    %
    %   A variable holds integer values if it has an integer class and double
    %   values if it has a floating-point class.
    %
    %   See also pcore.toTimetable, pcore.makeData, pcore.compress.

    arguments
        sensorTable timetable
        opts.TimezoneOffsetMin {mustBeNumeric, mustBeScalarOrEmpty} = []
        opts.Device = []
    end

    import pcore.internal.metadataIn
    import pcore.internal.metadataOut
    import pcore.internal.normalizeSensors
    import pcore.internal.sensorFromName
    import pcore.internal.sensorsOut
    import pcore.internal.throwInvalidData
    import pcore.internal.throwWrongValue

    time = sensorTable.Properties.RowTimes;
    if ~isdatetime(time)
        throwInvalidData("The row times of the timetable must be datetime values.");
    end
    if any(isnat(time))
        throwInvalidData("The row times must not contain NaT.");
    end
    timestamps = convertTo(time, "epochtime", "TicksPerSecond", 1000);
    % The epoch is interpreted in the given time zone, so zoned row times are
    % compared with a UTC value and row times without time zone with one without.
    restored = datetime(timestamps, ConvertFrom="epochtime", TicksPerSecond=1000);
    if time.TimeZone ~= ""
        restored.TimeZone = "UTC";
    end
    if any(restored ~= time)
        throwWrongValue("The row times must be whole milliseconds.");
    end

    customProperties = sensorTable.Properties.CustomProperties;
    nSensors = width(sensorTable);
    names = string(sensorTable.Properties.VariableNames);
    hasSensorTypes = isprop(customProperties, "PcoreSensor") ...
        && iscell(customProperties.PcoreSensor) && numel(customProperties.PcoreSensor) == nSensors;

    sensors = cell(nSensors, 1);
    for idxSensor = 1:nSensors
        if hasSensorTypes && isstruct(customProperties.PcoreSensor{idxSensor})
            sensor = customProperties.PcoreSensor{idxSensor};
        else
            sensor = sensorFromName(names(idxSensor));
        end
        values = sensorTable.(idxSensor);
        if ~(isnumeric(values) && iscolumn(values))
            throwInvalidData("The variable %s must be a numeric column.", names(idxSensor));
        end
        sensor.values = values;
        sensors{idxSensor} = sensor;
    end

    metadata = [];
    if isprop(customProperties, "PcoreMetadata")
        metadata = customProperties.PcoreMetadata;
    end
    if ~isempty(opts.TimezoneOffsetMin) || ~isempty(opts.Device)
        if isempty(metadata)
            metadata = struct();
        end
        if ~isempty(opts.TimezoneOffsetMin)
            metadata.timezoneOffsetMin = opts.TimezoneOffsetMin;
        end
        if ~isempty(opts.Device)
            metadata.device = opts.Device;
        end
    end

    data = struct();
    data.metadata = metadataOut(metadataIn(metadata));
    data.timestamps = timestamps;
    data.sensors = sensorsOut(normalizeSensors(sensors, "decompressed"));
end
