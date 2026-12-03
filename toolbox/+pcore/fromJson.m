function data = fromJson(text)
    %FROMJSON  Read decompressed pcore data from JSON text.
    %
    %   data = pcore.fromJson(text) reads the decompressed JSON form written by
    %   pcore.toJson and by the pcore libraries for TypeScript and C++, and
    %   returns decompressed data, see pcore.decompress. 64-bit integers are
    %   read without rounding.
    %
    %   The data is not validated against the rules of the pcore specification;
    %   pcore.compress does that. A missing channel counts as 0.
    %
    %   The JSON representation of compressed data (the protobuf JSON format of
    %   the Data message) is not supported yet and throws
    %   pcore:json:compressedFormNotSupported.
    %
    %   See also pcore.toJson, pcore.readJson.

    arguments
        text (1,1) string
    end

    import pcore.internal.getField
    import pcore.internal.json.decode
    import pcore.internal.json.toDouble
    import pcore.internal.json.toInt64
    import pcore.internal.metadataIn
    import pcore.internal.metadataOut
    import pcore.internal.normalizeSensors
    import pcore.internal.sensorsOut
    import pcore.internal.throwInvalidData

    raw = decode(text);
    if ~(isstruct(raw) && isscalar(raw))
        throwInvalidData("The JSON text must hold one object.");
    end
    if any(isfield(raw, ["compressedTimestampsContainer", "compressed_timestamps_container"]))
        error("pcore:json:compressedFormNotSupported", ...
            "The JSON text holds compressed data, which is not supported yet.");
    end
    if ~all(isfield(raw, ["timestamps", "sensors"]))
        throwInvalidData("The JSON object must have the fields timestamps and sensors.");
    end

    rawSensors = raw.sensors;
    if isstruct(rawSensors)
        rawSensors = num2cell(rawSensors(:));
    elseif isempty(rawSensors)
        rawSensors = cell(0, 1);
    elseif ~iscell(rawSensors)
        throwInvalidData("The sensors must be a list of objects.");
    end
    nSensors = numel(rawSensors);
    for idxSensor = 1:nSensors
        entry = rawSensors{idxSensor};
        if ~(isstruct(entry) && isscalar(entry))
            throwInvalidData("Sensor %d must be an object.", idxSensor);
        end
        valuesType = getField(entry, "valuesType");
        if ~(ischar(valuesType) && isrow(valuesType))
            throwInvalidData("Sensor %d has no valuesType.", idxSensor);
        end
        name = "The values of sensor " + idxSensor;
        switch string(valuesType)
            case "intValuesContainer"
                entry.values = toInt64(getField(entry, "values"), name);
            case "doubleValuesContainer"
                entry.values = toDouble(getField(entry, "values"), name);
            otherwise
                throwInvalidData("Sensor %d has the unsupported valuesType ""%s"".", idxSensor, valuesType);
        end
        rawSensors{idxSensor} = entry;
    end

    data = struct();
    data.metadata = metadataOut(metadataIn(getField(raw, "metadata")));
    data.timestamps = toInt64(raw.timestamps, "The timestamps");
    data.sensors = sensorsOut(normalizeSensors(rawSensors, "decompressed"));
end
