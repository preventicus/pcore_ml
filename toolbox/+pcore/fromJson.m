function data = fromJson(text, opts)
    %FROMJSON  Read pcore data from JSON text.
    %
    %   data = pcore.fromJson(text) reads either JSON form of pcore and returns
    %   decompressed data, see pcore.decompress:
    %
    %   - The decompressed form written by pcore.toJson and by the pcore
    %     libraries for TypeScript and C++. It is not validated against the
    %     rules of the pcore specification; pcore.compress does that. A missing
    %     channel counts as 0.
    %   - The JSON representation of compressed data that the pcore
    %     specification defines: the protobuf JSON format of the Data message,
    %     with everything that this format allows, e.g. numbers instead of
    %     strings for 64-bit integers and the field names of the proto file.
    %     It is validated like the content of a *.pcore file.
    %
    %   dataPb = pcore.fromJson(text, Form="compressed") returns valid
    %   compressed data instead: the Data message as a struct, see
    %   pcore.compress. Text in the decompressed form is compressed for that.
    %
    %   64-bit integers are read without rounding. Text that is not JSON or has
    %   neither form throws pcore:validation:invalidData.
    %
    %   See also pcore.toJson, pcore.readJson.

    arguments
        text (1,1) string
        opts.Form (1,1) string {mustBeMember(opts.Form, ["decompressed", "compressed"])} = "decompressed"
    end

    import pcore.compress
    import pcore.decompress
    import pcore.internal.getField
    import pcore.internal.isCompressedForm
    import pcore.internal.json.decode
    import pcore.internal.json.toDouble
    import pcore.internal.json.toInt64
    import pcore.internal.metadataIn
    import pcore.internal.metadataOut
    import pcore.internal.normalizeDataPb
    import pcore.internal.normalizeSensors
    import pcore.internal.sensorsOut
    import pcore.internal.throwInvalidData
    import pcore.internal.throwUndecodable
    import pcore.internal.validateCompressed

    raw = decode(text);
    if ~(isstruct(raw) && isscalar(raw))
        throwInvalidData("The JSON text must hold one object.");
    end
    if isCompressedForm(raw)
        try
            dataPb = pcore.pb.Data.fromJson(text);
        catch cause
            throwUndecodable(cause, "The JSON text");
        end
        if opts.Form == "compressed"
            validateCompressed(normalizeDataPb(dataPb));
            data = dataPb;
        else
            data = decompress(dataPb);
        end
        return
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
    if opts.Form == "compressed"
        data = compress(data);
    end
end
