function normalized = normalizeSensors(sensors, form)
    %NORMALIZESENSORS  Bring sensors into the internal form with fixed types.
    %
    %   normalized = normalizeSensors(sensors, form) converts a struct array or
    %   a cell array of sensor structs. FORM says where the values are stored:
    %   "decompressed" reads the field values, "compressed" reads
    %   int_values_container or double_values_container.
    %
    %   The result is a column struct array with the fields
    %     values               int64 or double column
    %     photoplethysmograph  [] or struct(wavelength_nm, color, channel)
    %     accelerometer        [] or struct(type, channel)
    %     electrocardiogram    [] or struct(channel)
    %   Enums are int32 numbers, channels and wavelengths are uint32, an unset
    %   light of a photoplethysmograph is [].
    %
    %   The sensor type fields of the input may use lowerCamelCase or proto
    %   names and enum names or numbers. A numeric values field becomes int64
    %   if it has an integer class and double if it has a floating-point class.
    %
    %   See also pcore.internal.sensorsOut.

    arguments
        sensors
        form (1,1) string {mustBeMember(form, ["decompressed", "compressed"])}
    end

    import pcore.internal.getField
    import pcore.internal.throwInvalidData

    template = struct("values", zeros(0, 1, "int64"), "photoplethysmograph", [], ...
        "accelerometer", [], "electrocardiogram", []);
    if isempty(sensors)
        normalized = repmat(template, 0, 1);
        return
    end
    if isstruct(sensors)
        sensors = num2cell(sensors(:));
    elseif ~iscell(sensors)
        throwInvalidData("The sensors must be a struct array or a cell array of structs.");
    end

    nSensors = numel(sensors);
    normalized = repmat(template, nSensors, 1);
    for idxSensor = 1:nSensors
        sensor = sensors{idxSensor};
        if ~(isstruct(sensor) && isscalar(sensor))
            throwInvalidData("Sensor %d must be a scalar struct.", idxSensor);
        end
        if form == "compressed"
            normalized(idxSensor).values = compressedValues(sensor, idxSensor);
        else
            normalized(idxSensor).values = plainValues(getField(sensor, "values"), idxSensor);
        end
        normalized(idxSensor) = setSensorType(normalized(idxSensor), sensor, idxSensor);
    end
end

function values = plainValues(values, idxSensor)
    %PLAINVALUES  Convert the values of a decompressed sensor to a column.

    arguments
        values
        idxSensor (1,1) double
    end

    import pcore.internal.castInteger
    import pcore.internal.throwInvalidData

    if isempty(values)
        % [] carries no type information and counts as "no integer values"; an
        % empty floating-point array with a shape such as zeros(0,1) stays double.
        if isfloat(values) && ~isequal(size(values), [0 0])
            values = zeros(0, 1);
        else
            values = zeros(0, 1, "int64");
        end
        return
    end
    if ~(isnumeric(values) || islogical(values)) || ~isreal(values) || ~isvector(values)
        throwInvalidData("The values of sensor %d must be a real numeric vector.", idxSensor);
    end
    if isfloat(values)
        values = double(values(:));
    else
        values = castInteger(values(:), "int64", "The values of sensor " + idxSensor);
    end
end

function values = compressedValues(sensor, idxSensor)
    %COMPRESSEDVALUES  Read the values container of a compressed sensor.

    arguments
        sensor (1,1) struct
        idxSensor (1,1) double
    end

    import pcore.internal.castInteger
    import pcore.internal.getField
    import pcore.internal.throwInvalidData

    intContainer = getField(sensor, ["int_values_container", "intValuesContainer"]);
    doubleContainer = getField(sensor, ["double_values_container", "doubleValuesContainer"]);
    hasIntValues = isstruct(intContainer) && ~isempty(intContainer);
    hasDoubleValues = isstruct(doubleContainer) && ~isempty(doubleContainer);
    if hasIntValues && hasDoubleValues
        throwInvalidData("Sensor %d has int values and double values.", idxSensor);
    end

    if hasDoubleValues
        values = getField(doubleContainer, "values");
        if ~(isnumeric(values) || islogical(values)) || ~isreal(values) || ~(isvector(values) || isempty(values))
            throwInvalidData("The double values of sensor %d must be a real numeric vector.", idxSensor);
        end
        values = double(values(:));
    else
        values = getField(intContainer, "values");
        if ~(isvector(values) || isempty(values))
            throwInvalidData("The int values of sensor %d must be a vector.", idxSensor);
        end
        values = castInteger(values(:), "int64", "The int values of sensor " + idxSensor);
        values = reshape(values, [], 1);
    end
end

function normalized = setSensorType(normalized, sensor, idxSensor)
    %SETSENSORTYPE  Copy the sensor type of a sensor with fixed types.

    arguments
        normalized (1,1) struct
        sensor (1,1) struct
        idxSensor (1,1) double
    end

    import pcore.internal.enumNumber
    import pcore.internal.getField
    import pcore.internal.scalarInteger
    import pcore.internal.throwInvalidData

    ppg = getField(sensor, "photoplethysmograph");
    acc = getField(sensor, "accelerometer");
    ecg = getField(sensor, "electrocardiogram");
    % A struct marks a sensor type as set, even if it has no fields, because all
    % fields of a sensor type have a default value.
    isTypeSet = [isSetType(ppg, idxSensor), isSetType(acc, idxSensor), isSetType(ecg, idxSensor)];
    if nnz(isTypeSet) > 1
        throwInvalidData("Sensor %d has more than one sensor type.", idxSensor);
    end

    if isTypeSet(1)
        wavelengthNm = getField(ppg, ["wavelengthNm", "wavelength_nm"]);
        color = getField(ppg, "color");
        if isstring(color) && (isempty(color) || all(ismissing(color) | color == ""))
            color = [];
        end
        if ~isempty(wavelengthNm) && ~isempty(color)
            throwInvalidData("The photoplethysmograph of sensor %d has a color and a wavelength.", idxSensor);
        end
        sensorType = struct("wavelength_nm", [], "color", [], "channel", []);
        sensorType.wavelength_nm = scalarInteger(wavelengthNm, "uint32", "wavelength_nm", []);
        if ~isempty(color)
            sensorType.color = enumNumber("color", color);
        end
        sensorType.channel = scalarInteger(getField(ppg, "channel"), "uint32", "channel", 0);
        normalized.photoplethysmograph = sensorType;
    elseif isTypeSet(2)
        sensorType = struct("type", int32(0), "channel", []);
        accelerometerType = getField(acc, "type");
        if ~isempty(accelerometerType)
            sensorType.type = enumNumber("accelerometerType", accelerometerType);
        end
        sensorType.channel = scalarInteger(getField(acc, "channel"), "uint32", "channel", 0);
        normalized.accelerometer = sensorType;
    elseif isTypeSet(3)
        sensorType = struct("channel", []);
        sensorType.channel = scalarInteger(getField(ecg, "channel"), "uint32", "channel", 0);
        normalized.electrocardiogram = sensorType;
    end
end

function isSet = isSetType(value, idxSensor)
    %ISSETTYPE  True if a sensor type field holds a sensor type.

    arguments
        value
        idxSensor (1,1) double
    end

    import pcore.internal.throwInvalidData

    isSet = isstruct(value) && ~isempty(value);
    if isSet && ~isscalar(value)
        throwInvalidData("The sensor type of sensor %d must be a scalar struct.", idxSensor);
    end
    if ~isSet && ~isempty(value)
        throwInvalidData("The sensor type of sensor %d must be a struct.", idxSensor);
    end
end
