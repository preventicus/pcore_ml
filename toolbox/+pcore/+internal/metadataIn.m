function metadataPb = metadataIn(metadata)
    %METADATAIN  Convert metadata to the protobuf form with fixed types.
    %
    %   metadataPb = metadataIn(metadata) returns a struct with the fields
    %   timezone_offset_min (int32), pcore_version, device and
    %   min_reader_version. A version is []
    %   or a struct with major, minor and patch (uint32). The device is [] or a
    %   struct with name, manufacturer, id (string) and firmware_version.
    %
    %   The input may use the lowerCamelCase names of the decompressed form or
    %   the names of the proto file. Empty metadata stays [].
    %
    %   See also pcore.internal.metadataOut.

    arguments
        metadata
    end

    import pcore.internal.getField
    import pcore.internal.scalarInteger
    import pcore.internal.throwInvalidData

    metadataPb = [];
    if isempty(metadata)
        return
    end
    if ~(isstruct(metadata) && isscalar(metadata))
        throwInvalidData("The metadata must be a scalar struct.");
    end

    metadataPb = struct();
    metadataPb.timezone_offset_min = scalarInteger( ...
        getField(metadata, ["timezoneOffsetMin", "timezone_offset_min"]), "int32", "timezone_offset_min", 0);
    metadataPb.pcore_version = versionIn(getField(metadata, ["pcoreVersion", "pcore_version"]), "pcore_version");
    metadataPb.device = [];
    metadataPb.min_reader_version = versionIn( ...
        getField(metadata, ["minReaderVersion", "min_reader_version"]), "min_reader_version");

    device = getField(metadata, "device");
    if isstruct(device) && isscalar(device)
        devicePb = struct();
        devicePb.name = textIn(getField(device, "name"), "device.name");
        devicePb.manufacturer = textIn(getField(device, "manufacturer"), "device.manufacturer");
        devicePb.id = textIn(getField(device, "id"), "device.id");
        devicePb.firmware_version = versionIn( ...
            getField(device, ["firmwareVersion", "firmware_version"]), "device.firmware_version");
        metadataPb.device = devicePb;
    elseif ~isempty(device)
        throwInvalidData("The device of the metadata must be a scalar struct.");
    end
end

function versionPb = versionIn(value, name)
    %VERSIONIN  Convert a version to a struct of three uint32 numbers, or [].

    arguments
        value
        name (1,1) string
    end

    import pcore.internal.getField
    import pcore.internal.scalarInteger
    import pcore.internal.throwInvalidData

    versionPb = [];
    if isempty(value)
        return
    end
    if ~(isstruct(value) && isscalar(value))
        throwInvalidData("%s must be a struct with major, minor and patch.", name);
    end
    versionPb = struct();
    for part = ["major", "minor", "patch"]
        versionPb.(part) = scalarInteger(getField(value, part), "uint32", name + "." + part, 0);
    end
end

function text = textIn(value, name)
    %TEXTIN  Convert a text field to a string scalar; an empty value yields "".

    arguments
        value
        name (1,1) string
    end

    import pcore.internal.throwInvalidData

    if isempty(value)
        text = "";
    elseif (ischar(value) && isrow(value)) || (isstring(value) && isscalar(value) && ~ismissing(value))
        text = string(value);
    else
        throwInvalidData("%s must be text.", name);
    end
end
