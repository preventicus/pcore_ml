function dataPb = fromJson(text, opts)
    %FROMJSON  Read compressed pcore data from JSON text.
    %
    %   dataPb = pcore.fromJson(text) reads either JSON form of pcore and
    %   returns valid compressed data: the Data message as a struct, see
    %   pcore.compress. pcore.decompress converts it into timestamps and values.
    %
    %   - The JSON representation of compressed data that the pcore
    %     specification defines: the protobuf JSON format of the Data message,
    %     with everything that this format allows, e.g. numbers instead of
    %     strings for 64-bit integers and the field names of the proto file.
    %     It is validated like the content of a *.pcore file.
    %   - The decompressed form written by pcore.toJson and by the pcore
    %     libraries for TypeScript and C++. It is compressed, which validates
    %     it, see pcore.compress. A missing channel counts as 0.
    %
    %   dataPb = pcore.fromJson(text, MaxSizeInBytes=n) rejects text of more
    %   than n bytes in UTF-8 with pcore:validation:invalidData before it is
    %   parsed. Set it for text from a source you do not control. The default
    %   is no limit.
    %
    %   Keys that pcore does not know are ignored in both forms, so that JSON
    %   of a newer version of the specification can be read.
    %
    %   Data that needs another version of the library throws
    %   pcore:validation:unsupportedVersion, see pcore.decompress.
    %
    %   64-bit integers are read without rounding. Text that is not JSON or has
    %   neither form, and structurally inconsistent data throw
    %   pcore:validation:invalidData; a value outside of its allowed range
    %   throws pcore:validation:wrongValue.
    %
    %   See also pcore.toJson, pcore.readJson, pcore.decompress.

    arguments
        text (1,1) string
        opts.MaxSizeInBytes (1,1) double {mustBeNonnegative} = Inf
    end

    import pcore.compress
    import pcore.internal.checkSize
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

    if isfinite(opts.MaxSizeInBytes)
        checkSize(numel(unicode2native(text, "UTF-8")), opts.MaxSizeInBytes, "The JSON text");
    end
    raw = decode(text);
    if ~(isstruct(raw) && isscalar(raw))
        throwInvalidData("The JSON text must hold one object.");
    end
    if isCompressedForm(raw)
        try
            dataPb = pcore.pb.Data.fromJson(text, IgnoreUnknownFields=true);
        catch cause
            throwUndecodable(cause, "The JSON text");
        end
        validateCompressed(normalizeDataPb(dataPb));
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
    dataPb = compress(data);
end
