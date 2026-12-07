function decompressedValues = validateCompressed(data)
    %VALIDATECOMPRESSED  Check whether compressed data may be decompressed.
    %
    %   validateCompressed(data) checks the version rule and then the twelve
    %   decompression rules of the pcore specification in their listed order.
    %   DATA must be normalized by normalizeDataPb. Data that needs another
    %   version throws pcore:validation:unsupportedVersion, structural problems
    %   throw pcore:validation:invalidData, values outside of their range throw
    %   pcore:validation:wrongValue.
    %
    %   In addition to the specification, the last timestamp must fit into
    %   int64 (checked after rule 7), because timestamps are handled as int64.
    %
    %   decompressedValues = validateCompressed(data) also returns what rule 8
    %   had to compute, so that pcore.decompress does not compute it again: a
    %   cell column with the decompressed values of every sensor with integer
    %   values ([] for the others).
    %
    %   See also pcore.internal.validateDecompressed, pcore.internal.normalizeDataPb.

    arguments
        data (1,1) struct
    end

    import pcore.internal.decompressIntValues
    import pcore.internal.throwInvalidData
    import pcore.internal.throwWrongValue
    import pcore.internal.validateSensorTypes
    import pcore.internal.validateTimezoneOffset
    import pcore.internal.validateVersion

    % Version rule: checked first, because data of a newer version may violate
    % the rules below on purpose.
    validateVersion(data.metadata, "decompress");

    container = data.container;
    sensors = data.sensors;
    nSensors = numel(sensors);

    % Rule 1
    if isempty(container)
        throwInvalidData("There is no compressed_timestamps_container.");
    end
    outerMs = container.outerMs;
    innerMs = container.innerMs;
    sectionsSizes = container.sectionsSizes;
    nSections = numel(sectionsSizes);
    if nSections == 0 && isempty(outerMs) && isempty(innerMs)
        throwInvalidData("The compressed_timestamps_container has no section.");
    end
    if nSensors == 0
        throwInvalidData("There must be at least one sensor.");
    end

    % Rule 2
    if numel(outerMs) ~= nSections || numel(innerMs) ~= nSections
        throwInvalidData("outer_sections_durations_ms (%d), inner_sections_durations_ms (%d) and " ...
            + "sections_sizes (%d) must have the same length.", numel(outerMs), numel(innerMs), nSections);
    end

    % Rule 3: summed up in int64, see the arithmetic rule of the specification.
    nTimestamps = sum(sectionsSizes, "native");
    for idxSensor = 1:nSensors
        nValues = numel(sensors(idxSensor).values);
        if nValues ~= nTimestamps
            throwInvalidData("Sensor %d has %d values, but the sections hold %d timestamps.", ...
                idxSensor, nValues, nTimestamps);
        end
    end

    % Rule 4
    if any(sectionsSizes <= 0)
        throwInvalidData("All sections_sizes must be greater than 0.");
    end

    % Rule 5
    if outerMs(1) ~= 0
        throwInvalidData("The first element of outer_sections_durations_ms must be 0.");
    end

    % Rule 6: a section must start after the last timestamp of the previous one.
    % The product can saturate at intmax("int64"), which is still greater than
    % any uint32 duration.
    coveredMs = (sectionsSizes(1:end-1) - 1) .* innerMs(1:end-1);
    if any(outerMs(2:end) <= coveredMs)
        throwInvalidData("The sections must not overlap.");
    end

    % Rule 7
    if any((innerMs == 0) ~= (sectionsSizes == 1))
        throwInvalidData("inner_sections_durations_ms must be 0 exactly for sections with a single timestamp.");
    end

    % Not part of the specification. The sum is formed in uint64, because int64
    % saturates exactly at the largest timestamp, which is valid. All terms are
    % at least 0 and the product is below 2^64; a sum that saturates at
    % intmax("uint64") is beyond int64 as well.
    lastMs = container.firstMs + sum(uint64(outerMs), "native") ...
        + uint64(sectionsSizes(end) - 1) * uint64(innerMs(end));
    if lastMs > uint64(intmax("int64"))
        throwWrongValue("The last timestamp does not fit into int64.");
    end

    % Rule 8
    decompressedValues = cell(nSensors, 1);
    for idxSensor = 1:nSensors
        if isinteger(sensors(idxSensor).values)
            [decompressedValues{idxSensor}, hasOverflow] = decompressIntValues(sensors(idxSensor).values);
            if hasOverflow
                throwWrongValue("A decompressed value of sensor %d does not fit into int64.", idxSensor);
            end
        end
    end

    % Rule 9
    for idxSensor = 1:nSensors
        if isfloat(sensors(idxSensor).values) && ~all(isfinite(sensors(idxSensor).values))
            throwWrongValue("The values of sensor %d must be finite.", idxSensor);
        end
    end

    % Rule 10
    validateTimezoneOffset(data.metadata);

    % Rules 11 and 12
    validateSensorTypes(sensors, false);
end
