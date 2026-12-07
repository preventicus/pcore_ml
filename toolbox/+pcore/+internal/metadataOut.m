function metadata = metadataOut(metadataPb)
    %METADATAOUT  Convert metadata from the protobuf form to the decompressed form.
    %
    %   metadata = metadataOut(metadataPb) renames the fields of the normalized
    %   protobuf form to lowerCamelCase. Empty metadata stays [].
    %
    %   See also pcore.internal.metadataIn.

    arguments
        metadataPb
    end

    metadata = [];
    if isempty(metadataPb)
        return
    end
    metadata = struct();
    metadata.timezoneOffsetMin = metadataPb.timezone_offset_min;
    metadata.pcoreVersion = metadataPb.pcore_version;
    metadata.device = [];
    if ~isempty(metadataPb.device)
        device = struct();
        device.name = metadataPb.device.name;
        device.manufacturer = metadataPb.device.manufacturer;
        device.id = metadataPb.device.id;
        device.firmwareVersion = metadataPb.device.firmware_version;
        metadata.device = device;
    end
    metadata.minReaderVersion = metadataPb.min_reader_version;
end
