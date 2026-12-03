function data = decompress(dataPb)
    %DECOMPRESS  Convert the Data message of pcore into decompressed data.
    %
    %   data = pcore.decompress(dataPb) validates DATAPB according to the
    %   decompression rules of the pcore specification and returns a struct
    %   with the fields
    %
    %     metadata    [] or a struct with timezoneOffsetMin (int32, minutes),
    %                 pcoreVersion and device
    %     timestamps  int64 column, Unix timestamps in milliseconds (UTC)
    %     sensors     column struct array with
    %                   values               int64 or double column, one value
    %                                        per timestamp
    %                   photoplethysmograph  [] or struct(wavelengthNm, color, channel)
    %                   accelerometer        [] or struct(type, channel)
    %                   electrocardiogram    [] or struct(channel)
    %
    %   Enums are names without prefix, e.g. "GREEN" or "X_COORDINATE". The
    %   order of the sensors is kept. Sensors without sensor type and sensors
    %   with the same identification are accepted, because files written before
    %   the channel fields existed may contain them.
    %
    %   DATAPB is the Data message as a struct, see pcore.compress.
    %
    %   Structurally inconsistent data throws pcore:validation:invalidData, a
    %   value outside of its allowed range throws pcore:validation:wrongValue.
    %
    %   See also pcore.compress, pcore.toTimetable, pcore.validate.

    arguments
        dataPb (1,1) struct
    end

    import pcore.internal.decompressIntValues
    import pcore.internal.decompressTimestamps
    import pcore.internal.metadataOut
    import pcore.internal.normalizeDataPb
    import pcore.internal.sensorsOut
    import pcore.internal.validateCompressed

    normalized = normalizeDataPb(dataPb);
    validateCompressed(normalized);

    container = normalized.container;
    sensors = normalized.sensors;
    for idxSensor = 1:numel(sensors)
        if isinteger(sensors(idxSensor).values)
            sensors(idxSensor).values = decompressIntValues(sensors(idxSensor).values);
        end
    end

    data = struct();
    data.metadata = metadataOut(normalized.metadata);
    data.timestamps = decompressTimestamps(container.firstMs, container.outerMs, ...
        container.innerMs, container.sectionsSizes);
    data.sensors = sensorsOut(sensors);
end
