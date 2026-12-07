function [container, compressedValues] = validateDecompressed(data)
    %VALIDATEDECOMPRESSED  Check whether decompressed data may be compressed.
    %
    %   validateDecompressed(data) checks the version rule and then the twelve
    %   compression rules of the pcore specification in their listed order.
    %   DATA must be normalized by normalizeData. Data of a version that this
    %   library does not support throws pcore:validation:unsupportedVersion,
    %   structural problems throw pcore:validation:invalidData, values outside
    %   of their range throw pcore:validation:wrongValue.
    %
    %   [container, compressedValues] = validateDecompressed(data) also returns
    %   what rules 5 and 6 had to compute, so that pcore.compress does not
    %   compute it again: the compressed timestamps as a struct with firstMs,
    %   outerMs, innerMs and sectionsSizes, and a cell column with the
    %   compressed values of every sensor with integer values ([] for the
    %   others).
    %
    %   See also pcore.internal.validateCompressed, pcore.internal.normalizeData.

    arguments
        data (1,1) struct
    end

    import pcore.internal.compressIntValues
    import pcore.internal.compressTimestamps
    import pcore.internal.throwInvalidData
    import pcore.internal.throwWrongValue
    import pcore.internal.validateSensorTypes
    import pcore.internal.validateTimezoneOffset
    import pcore.internal.validateVersion

    % Version rule: checked first, because data of a newer version may violate
    % the rules below on purpose.
    validateVersion(data.metadata, "compress");

    timestamps = data.timestamps;
    sensors = data.sensors;
    nTimestamps = numel(timestamps);
    nSensors = numel(sensors);

    % Rule 1
    if nTimestamps == 0
        throwInvalidData("There must be at least one timestamp.");
    end
    if nSensors == 0
        throwInvalidData("There must be at least one sensor.");
    end

    % Rule 2
    for idxSensor = 1:nSensors
        nValues = numel(sensors(idxSensor).values);
        if nValues ~= nTimestamps
            throwInvalidData("Sensor %d has %d values, but there are %d timestamps.", ...
                idxSensor, nValues, nTimestamps);
        end
    end

    % Rule 3
    if any(timestamps(2:end) <= timestamps(1:end-1))
        throwInvalidData("The timestamps must be strictly increasing.");
    end

    % Rule 4
    if timestamps(1) < 0
        throwWrongValue("The timestamps must not be negative.");
    end

    % Rule 5: the durations are stored as uint32.
    maxDurationMs = double(intmax("uint32"));
    [firstMs, outerMs, innerMs, sectionsSizes] = compressTimestamps(timestamps);
    if any(outerMs > maxDurationMs) || any(innerMs > maxDurationMs)
        throwWrongValue("The time between two timestamps or two sections must be at most %d ms.", ...
            maxDurationMs);
    end

    container = struct("firstMs", firstMs, "outerMs", outerMs, "innerMs", innerMs, ...
        "sectionsSizes", sectionsSizes);

    % Rule 6
    compressedValues = cell(nSensors, 1);
    for idxSensor = 1:nSensors
        if isinteger(sensors(idxSensor).values)
            [compressedValues{idxSensor}, hasOverflow] = compressIntValues(sensors(idxSensor).values);
            if hasOverflow
                throwWrongValue("A difference between two values of sensor %d does not fit into int64.", ...
                    idxSensor);
            end
        end
    end

    % Rule 7
    for idxSensor = 1:nSensors
        if isfloat(sensors(idxSensor).values) && ~all(isfinite(sensors(idxSensor).values))
            throwWrongValue("The values of sensor %d must be finite.", idxSensor);
        end
    end

    % Rule 8
    validateTimezoneOffset(data.metadata);

    % Rules 9 to 12
    validateSensorTypes(sensors, true);
end
