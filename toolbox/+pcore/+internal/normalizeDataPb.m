function normalized = normalizeDataPb(dataPb)
    %NORMALIZEDATAPB  Bring compressed data into the internal form with fixed types.
    %
    %   normalized = normalizeDataPb(dataPb) returns a struct with the fields
    %     metadata   [] or the protobuf form, see metadataIn
    %     container  [] if there is no compressed_timestamps_container, else a
    %                struct with firstMs (uint64 scalar, as in the proto file)
    %                and the int64 columns outerMs, innerMs and sectionsSizes
    %     sensors    column struct array with compressed values, see
    %                normalizeSensors
    %
    %   DATAPB is the Data message of pcore.proto as a struct. Its fields may
    %   use the names of the proto file or lowerCamelCase. The durations and
    %   sizes are returned as int64, because the pcore specification requires
    %   64-bit arithmetic for them. The rules of the specification are not
    %   checked here, see validateCompressed. This includes a first timestamp
    %   beyond int64: rejecting it here would come before the version rule.
    %
    %   See also pcore.internal.normalizeData, pcore.internal.validateCompressed.

    arguments
        dataPb (1,1) struct
    end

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
        % The first timestamp keeps the class of the proto file. Whether it fits
        % into int64, in which timestamps are handled, is a matter of the
        % rules and their order, so validateCompressed checks it.
        container.firstMs = scalarInteger( ...
            getField(containerPb, ["first_unix_timestamp_ms", "firstUnixTimestampMs"]), ...
            "uint64", "first_unix_timestamp_ms", 0);
        container.outerMs = repeatedUint32In(containerPb, ...
            ["outer_sections_durations_ms", "outerSectionsDurationsMs"]);
        container.innerMs = repeatedUint32In(containerPb, ...
            ["inner_sections_durations_ms", "innerSectionsDurationsMs"]);
        container.sectionsSizes = repeatedUint32In(containerPb, ["sections_sizes", "sectionsSizes"]);
        normalized.container = container;
    elseif ~isempty(containerPb)
        throwInvalidData("The compressed_timestamps_container must be a scalar struct.");
    end

    normalized.sensors = normalizeSensors(getField(dataPb, "sensors"), "compressed");
end

function values = repeatedUint32In(containerPb, names)
    %REPEATEDUINT32IN  Read a repeated uint32 field as int64 column.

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
