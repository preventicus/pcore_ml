function normalized = normalizeData(data)
    %NORMALIZEDATA  Bring decompressed data into the internal form with fixed types.
    %
    %   normalized = normalizeData(data) returns a struct with the fields
    %     metadata    [] or the protobuf form, see metadataIn
    %     timestamps  int64 column, Unix timestamps in milliseconds (UTC)
    %     sensors     column struct array, see normalizeSensors
    %
    %   The timestamps of DATA may be integers of any numeric class or
    %   datetime values. Missing fields count as empty. Values of a wrong type
    %   throw pcore:validation:invalidData, numbers that cannot be converted
    %   without loss throw pcore:validation:wrongValue. The rules of the pcore
    %   specification are not checked here, see validateDecompressed.
    %
    %   See also pcore.internal.normalizeDataPb, pcore.internal.validateDecompressed.

    arguments
        data (1,1) struct
    end

    import pcore.internal.castInteger
    import pcore.internal.getField
    import pcore.internal.metadataIn
    import pcore.internal.normalizeSensors
    import pcore.internal.throwInvalidData

    normalized = struct();
    normalized.metadata = metadataIn(getField(data, "metadata"));

    timestamps = getField(data, "timestamps");
    if isempty(timestamps)
        timestamps = zeros(0, 1, "int64");
    elseif ~isvector(timestamps)
        throwInvalidData("The timestamps must be a vector.");
    elseif isdatetime(timestamps)
        if any(isnat(timestamps))
            throwInvalidData("The timestamps must not contain NaT.");
        end
        timestamps = convertTo(timestamps(:), "epochtime", "TicksPerSecond", 1000);
    else
        timestamps = castInteger(timestamps(:), "int64", "The timestamps");
    end
    normalized.timestamps = timestamps;

    normalized.sensors = normalizeSensors(getField(data, "sensors"), "decompressed");
end
