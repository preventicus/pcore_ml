function data = readDecompressed(root)
    %READDECOMPRESSED  Read decompressed data from parsed decompressed JSON.
    %
    %   data = readDecompressed(root) converts the JSON object ROOT, as
    %   pcore.pb.runtime.jsonParse returns it, to decompressed data for
    %   pcore.compress. The JSON is read like the pcore libraries for
    %   TypeScript and C++ read it:
    %     - A value of the wrong JSON type throws pcore:validation:invalidData:
    %       timestamps and values must be lists of numbers, sensors a list of
    %       objects, valuesType text, wavelengthNm and channel numbers, color
    %       and type text or a number, a sensor type and the metadata objects.
    %       null is a wrong type everywhere except inside of the metadata.
    %     - A number of the right JSON type that has a fraction or does not
    %       fit throws pcore:validation:wrongValue.
    %     - The metadata is read as the protobuf JSON format of the Metadata
    %       message; every problem in it throws pcore:validation:invalidData.
    %     - An enum is its name without prefix in capital letters ("GREEN") or
    %       a number. Any other text is an unknown name and counts as 0
    %       (UNSPECIFIED), which the rules of the specification reject.
    %     - Keys are the lowerCamelCase names; unknown keys are ignored.
    %   The shape of the whole text is checked before the first number is
    %   converted, and the version rule before that conversion, so that data
    %   with several problems reports the same error as in the other libraries.
    %
    %   No message quotes a value of the JSON text, see AGENTS.md.
    %
    %   See also pcore.fromJson, pcore.pb.runtime.jsonParse.

    arguments
        root (1,1) struct
    end

    import pcore.internal.metadataIn
    import pcore.internal.throwInvalidData
    import pcore.internal.validateVersion

    [timestampsNode, hasTimestamps] = member(root, "timestamps");
    if ~hasTimestamps || ~isNumberList(timestampsNode)
        throwInvalidData("The timestamps must be a list of numbers.");
    end
    [sensorNodes, hasSensors] = member(root, "sensors");
    if ~hasSensors || ~isList(sensorNodes)
        throwInvalidData("The sensors must be a list.");
    end
    % A list of numbers or of text is one node; none of its elements is an object.
    if isstruct(sensorNodes)
        throwInvalidData("Sensor 1 must be an object.");
    end
    nSensors = numel(sensorNodes);
    for idxSensor = 1:nSensors
        checkSensor(sensorNodes{idxSensor}, idxSensor);
    end

    data = struct();
    [metadataNode, hasMetadata] = member(root, "metadata");
    if hasMetadata
        if ~isObject(metadataNode)
            throwInvalidData("The metadata must be an object.");
        end
        try
            data.metadata = pcore.pb.runtime.jsonMessageValue("pcore.pb.Data.Metadata", metadataNode, true);
        catch cause
            if ~startsWith(cause.identifier, "protobuf:")
                rethrow(cause);
            end
            % The message of the generated reader may quote the value.
            throwInvalidData("The metadata has a field of a wrong type or value.");
        end
    end

    isIntValues = false(nSensors, 1);
    for idxSensor = 1:nSensors
        valuesType = member(sensorNodes{idxSensor}, "valuesType");
        if ~ismember(valuesType, ["intValuesContainer", "doubleValuesContainer"])
            throwInvalidData("Sensor %d must have the valuesType intValuesContainer or " ...
                + "doubleValuesContainer.", idxSensor);
        end
        isIntValues(idxSensor) = valuesType == "intValuesContainer";
    end

    % Everything above is the shape; the version rule comes before all values.
    if hasMetadata
        validateVersion(metadataIn(data.metadata), "compress");
    end

    data.timestamps = integersOf(timestampsNode, "The timestamps");
    sensors = cell(nSensors, 1);
    for idxSensor = 1:nSensors
        sensors{idxSensor} = sensorOf(sensorNodes{idxSensor}, isIntValues(idxSensor), idxSensor);
    end
    data.sensors = sensors;
end

function checkSensor(node, idxSensor)
    %CHECKSENSOR  Check the JSON types of one sensor.

    arguments
        node
        idxSensor (1,1) double
    end

    import pcore.internal.throwInvalidData

    if ~isObject(node)
        throwInvalidData("Sensor %d must be an object.", idxSensor);
    end
    [valuesType, hasValuesType] = member(node, "valuesType");
    [values, hasValues] = member(node, "values");
    if ~hasValuesType || ~isstring(valuesType) || ~hasValues || ~isNumberList(values)
        throwInvalidData("Sensor %d must have a valuesType and a list of numbers as values.", idxSensor);
    end

    [ppg, hasPpg] = member(node, "photoplethysmograph");
    [acc, hasAcc] = member(node, "accelerometer");
    [ecg, hasEcg] = member(node, "electrocardiogram");
    if hasPpg + hasAcc + hasEcg > 1
        throwInvalidData("Sensor %d has more than one sensor type.", idxSensor);
    end
    if hasPpg
        isWellFormed = isObject(ppg) && isOptional(ppg, "color", ["text", "number"]) ...
            && isOptional(ppg, "wavelengthNm", "number") && isOptional(ppg, "channel", "number");
        if ~isWellFormed
            throwInvalidData("The photoplethysmograph of sensor %d has a field of a wrong type.", idxSensor);
        end
        [~, hasColor] = member(ppg, "color");
        [~, hasWavelength] = member(ppg, "wavelengthNm");
        if hasColor && hasWavelength
            throwInvalidData("The photoplethysmograph of sensor %d has a color and a wavelength.", idxSensor);
        end
    elseif hasAcc
        isWellFormed = isObject(acc) && isOptional(acc, "type", ["text", "number"]) ...
            && isOptional(acc, "channel", "number");
        if ~isWellFormed
            throwInvalidData("The accelerometer of sensor %d has a field of a wrong type.", idxSensor);
        end
    elseif hasEcg
        if ~(isObject(ecg) && isOptional(ecg, "channel", "number"))
            throwInvalidData("The electrocardiogram of sensor %d has a field of a wrong type.", idxSensor);
        end
    end
end

function sensor = sensorOf(node, isIntValues, idxSensor)
    %SENSOROF  Decompressed sensor of a checked JSON object.

    arguments
        node (1,1) struct
        isIntValues (1,1) logical
        idxSensor (1,1) double
    end

    sensor = struct();
    name = "The values of sensor " + idxSensor;
    if isIntValues
        sensor.values = integersOf(member(node, "values"), name);
    else
        sensor.values = doublesOf(member(node, "values"));
    end

    [ppg, hasPpg] = member(node, "photoplethysmograph");
    [acc, hasAcc] = member(node, "accelerometer");
    [ecg, hasEcg] = member(node, "electrocardiogram");
    if hasPpg
        sensorType = struct();
        [color, hasColor] = member(ppg, "color");
        [wavelengthNm, hasWavelength] = member(ppg, "wavelengthNm");
        if hasColor
            sensorType.color = enumOf("color", color);
        elseif hasWavelength
            sensorType.wavelengthNm = numberOf(wavelengthNm);
        end
        sensorType.channel = channelOf(ppg);
        sensor.photoplethysmograph = sensorType;
    elseif hasAcc
        sensorType = struct();
        [accelerometerType, hasType] = member(acc, "type");
        if hasType
            sensorType.type = enumOf("accelerometerType", accelerometerType);
        end
        sensorType.channel = channelOf(acc);
        sensor.accelerometer = sensorType;
    elseif hasEcg
        sensor.electrocardiogram = struct("channel", channelOf(ecg));
    end
end

function channel = channelOf(typeNode)
    %CHANNELOF  Channel of a sensor type; a missing channel counts as 0.

    arguments
        typeNode (1,1) struct
    end

    [node, hasChannel] = member(typeNode, "channel");
    channel = 0;
    if hasChannel
        channel = numberOf(node);
    end
end

function number = enumOf(kind, node)
    %ENUMOF  Number of an enum that is given as name or as number.
    %   Only the exact name counts; every other text is an unknown name.

    arguments
        kind (1,1) string
        node
    end

    import pcore.internal.enumNames

    if isstring(node)
        number = int32(find(enumNames(kind) == node, 1) - 1);
        if isempty(number)
            number = int32(0);
        end
    else
        number = numberOf(node);
    end
end

function number = numberOf(node)
    %NUMBEROF  Double of the text of a JSON number.
    %   Whether it is an integer of the allowed range is checked by the caller.

    arguments
        node (1,:) char
    end

    number = double(string(node));
end

function values = integersOf(node, name)
    %INTEGERSOF  int64 column of a list of numbers, without rounding.

    arguments
        node
        name (1,1) string
    end

    import pcore.internal.castInteger
    import pcore.internal.throwWrongValue

    values = zeros(0, 1, "int64");
    if iscell(node)
        return
    end
    chars = node.numbers;
    nNumbers = nnz(chars == ',') + 1;
    hasOnlyDigits = ~any(chars == '.' | chars == 'e' | chars == 'E');
    if hasOnlyDigits
        % sscanf is much faster than converting single numbers. It saturates,
        % so a result at a limit of int64 may stand for a larger number.
        [values, ~, ~, idxNext] = sscanf(chars, "%ld ,");
        isRead = numel(values) == nNumbers && all(isspace(chars(idxNext:end))) ...
            && ~any(values == intmax("int64") | values == intmin("int64"));
        if isRead
            return
        end
    end

    tokens = strip(split(string(chars), ","));
    isDigits = ~contains(tokens, [".", "e", "E"]);
    values = zeros(nNumbers, 1, "int64");
    if any(isDigits)
        digits = tokens(isDigits);
        % JSON allows no leading zeros, so only -0 is not written as %d writes it.
        digits(digits == "-0") = "0";
        integers = sscanf(char(join(digits, ",")), "%ld,");
        if numel(integers) ~= numel(digits) || any(compose("%d", integers) ~= digits)
            throwWrongValue("%s must fit into int64.", name);
        end
        values(isDigits) = integers;
    end
    if ~all(isDigits)
        % A number with a fraction or an exponent is the double that it denotes.
        values(~isDigits) = castInteger(double(tokens(~isDigits)), "int64", name);
    end
end

function values = doublesOf(node)
    %DOUBLESOF  double column of a list of numbers.
    %   A number beyond the range of double becomes infinite, which the rules
    %   of the specification reject.

    arguments
        node
    end

    values = zeros(0, 1);
    if iscell(node)
        return
    end
    chars = node.numbers;
    [values, ~, ~, idxNext] = sscanf(chars, "%f ,");
    if numel(values) ~= nnz(chars == ',') + 1 || ~all(isspace(chars(idxNext:end)))
        values = double(strip(split(string(chars), ",")));
    end
end

function [value, isPresent] = member(object, key)
    %MEMBER  Value of a key of a JSON object. The last one counts, as in JSON.parse.

    arguments
        object (1,1) struct
        key (1,1) string
    end

    idxMember = find(object.keys == key, 1, "last");
    isPresent = ~isempty(idxMember);
    value = [];
    if isPresent
        value = object.values{idxMember};
    end
end

function isValid = isOptional(object, key, kinds)
    %ISOPTIONAL  True if a key is missing or its value has one of the JSON types.

    arguments
        object (1,1) struct
        key (1,1) string
        kinds (1,:) string {mustBeMember(kinds, ["text", "number"])}
    end

    [value, isPresent] = member(object, key);
    isText = isstring(value) && isscalar(value);
    isNumber = ischar(value);
    isValid = ~isPresent || (isText && ismember("text", kinds)) || (isNumber && ismember("number", kinds));
end

function isValid = isObject(node)
    %ISOBJECT  True for a JSON object of jsonParse.

    arguments
        node
    end

    isValid = isstruct(node) && isfield(node, "keys");
end

function isValid = isList(node)
    %ISLIST  True for a JSON array of jsonParse.

    arguments
        node
    end

    isValid = iscell(node) || (isstruct(node) && any(isfield(node, ["numbers", "texts"])));
end

function isValid = isNumberList(node)
    %ISNUMBERLIST  True for a JSON array that only holds numbers, also an empty one.

    arguments
        node
    end

    isValid = (iscell(node) && isempty(node)) || (isstruct(node) && isfield(node, "numbers"));
end
