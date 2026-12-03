function normalized = normalizeDataPb(dataPb)
    %NORMALIZEDATAPB  Bring compressed data into the internal form with fixed types.
    %
    %   normalized = normalizeDataPb(dataPb) returns a struct with the fields
    %     metadata   [] or the protobuf form, see metadataIn
    %     container  [] if there is no compressed_timestamps_container, else a
    %                struct with firstMs (int64 scalar) and the int64 columns
    %                outerMs, innerMs and sectionsSizes
    %     sensors    column struct array with compressed values, see
    %                normalizeSensors
    %
    %   DATAPB is the Data message of pcore.proto as a struct. Its fields may
    %   use the names of the proto file or lowerCamelCase. The durations and
    %   sizes are returned as int64, because the pcore specification requires
    %   64-bit arithmetic for them. The rules of the specification are not
    %   checked here, see validateCompressed.
    %
    %   See also pcore.internal.normalizeData, pcore.internal.validateCompressed.

    arguments
        dataPb (1,1) struct
    end

    import pcore.internal.castInteger
    import pcore.internal.getField
    import pcore.internal.metadataIn
    import pcore.internal.normalizeSensors
    import pcore.internal.scalarInteger
    import pcore.internal.throwInvalidData

    normalized = struct();
    normalized.metadata = metadataIn(getField(dataPb, "metadata"));
    normalized.container = [];

    containerPb = getField(dataPb, ["compressed_timestamps_container", "compressedTimestampsContainer"]);
    if isstruct(containerPb) && isscalar(containerPb)
        container = struct();
        firstMs = scalarInteger(getField(containerPb, ["first_unix_timestamp_ms", "firstUnixTimestampMs"]), ...
            "uint64", "first_unix_timestamp_ms", 0);
        % Timestamps are handled as int64, see the arithmetic rule of the specification.
        container.firstMs = castInteger(firstMs, "int64", "first_unix_timestamp_ms");
        container.outerMs = durationsIn(containerPb, ...
            ["outer_sections_durations_ms", "outerSectionsDurationsMs"]);
        container.innerMs = durationsIn(containerPb, ...
            ["inner_sections_durations_ms", "innerSectionsDurationsMs"]);
        container.sectionsSizes = durationsIn(containerPb, ["sections_sizes", "sectionsSizes"]);
        normalized.container = container;
    elseif ~isempty(containerPb)
        throwInvalidData("The compressed_timestamps_container must be a scalar struct.");
    end

    normalized.sensors = normalizeSensors(getField(dataPb, "sensors"), "compressed");
end

function values = durationsIn(containerPb, names)
    %DURATIONSIN  Read a repeated uint32 field as int64 column.

    arguments
        containerPb (1,1) struct
        names (1,:) string
    end

    import pcore.internal.castInteger
    import pcore.internal.getField

    values = getField(containerPb, names);
    values = castInteger(values(:), "uint32", names(1));
    values = int64(reshape(values, [], 1));
end
