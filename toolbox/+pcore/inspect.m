function info = inspect(data)
    %INSPECT  Summarize pcore data without decompressing it.
    %
    %   info = pcore.inspect(data) returns a struct with the fields
    %     firstUnixTimestampMs  first timestamp (int64), 0 if there is none
    %     lastUnixTimestampMs   last timestamp (int64), 0 if there is none
    %     firstTime, lastTime   the same as datetime in UTC, NaT if there is none
    %     nSections             number of sections of constant sampling interval
    %     nElements             number of timestamps, i.e. values per sensor
    %     sensorNames           string column with a short name per sensor, e.g.
    %                           "ppg_green_0", "acc_x_0" or "ecg_1"
    %
    %   DATA is compressed data (the Data message as a struct, see
    %   pcore.compress) or decompressed data (see pcore.makeData). The data is
    %   not validated; call pcore.validate first if it comes from an untrusted
    %   source.
    %
    %   See also pcore.validate, pcore.decompress.

    arguments
        data (1,1) struct
    end

    import pcore.internal.compressTimestamps
    import pcore.internal.isCompressedForm
    import pcore.internal.normalizeData
    import pcore.internal.normalizeDataPb
    import pcore.internal.sensorName

    if isCompressedForm(data)
        normalized = normalizeDataPb(data);
        if isempty(normalized.container)
            firstMs = int64(0);
            outerMs = zeros(0, 1, "int64");
            innerMs = zeros(0, 1, "int64");
            sectionsSizes = zeros(0, 1, "int64");
        else
            firstMs = normalized.container.firstMs;
            outerMs = normalized.container.outerMs;
            innerMs = normalized.container.innerMs;
            sectionsSizes = normalized.container.sectionsSizes;
        end
    else
        normalized = normalizeData(data);
        [firstMs, outerMs, innerMs, sectionsSizes] = compressTimestamps(normalized.timestamps);
    end

    nSections = numel(sectionsSizes);
    hasTimestamps = nSections > 0 && numel(outerMs) == nSections && numel(innerMs) == nSections;
    info = struct();
    info.firstUnixTimestampMs = firstMs;
    if hasTimestamps
        info.lastUnixTimestampMs = firstMs + sum(outerMs, "native") + (sectionsSizes(end) - 1) * innerMs(end);
        info.firstTime = toTime(info.firstUnixTimestampMs);
        info.lastTime = toTime(info.lastUnixTimestampMs);
    else
        info.lastUnixTimestampMs = firstMs;
        info.firstTime = NaT(TimeZone="UTC");
        info.lastTime = NaT(TimeZone="UTC");
    end
    info.nSections = nSections;
    info.nElements = sum(sectionsSizes, "native");

    nSensors = numel(normalized.sensors);
    info.sensorNames = strings(nSensors, 1);
    for idxSensor = 1:nSensors
        info.sensorNames(idxSensor) = sensorName(normalized.sensors(idxSensor), idxSensor);
    end
end

function time = toTime(unixTimestampMs)
    %TOTIME  Convert a Unix timestamp in milliseconds to a datetime in UTC.

    arguments
        unixTimestampMs (1,1) int64
    end

    time = datetime(unixTimestampMs, ConvertFrom="epochtime", TicksPerSecond=1000, TimeZone="UTC", ...
        Format="yyyy-MM-dd HH:mm:ss.SSS");
end
