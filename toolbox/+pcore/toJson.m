function text = toJson(data, opts)
    %TOJSON  Write decompressed pcore data as JSON text.
    %
    %   text = pcore.toJson(data) returns the decompressed JSON form that the
    %   pcore libraries for TypeScript and C++ also read and write:
    %
    %     {"metadata": {...},
    %      "timestamps": [...],
    %      "sensors": [{"valuesType": "intValuesContainer", "values": [...],
    %                   "photoplethysmograph": {"color": "GREEN", "channel": 0}}]}
    %
    %   Timestamps and values are absolute. int64 values are written with all
    %   digits and double values so that they read back unchanged.
    %
    %   text = pcore.toJson(data, PrettyPrint=true) adds line breaks and
    %   indentation. The number arrays stay on one line each.
    %
    %   DATA is decompressed data, see pcore.makeData. It is not validated
    %   against the rules of the pcore specification, so that data of files
    %   written before the channel fields existed can be written. Only
    %   non-finite double values are rejected, because JSON cannot hold them.
    %
    %   This is not the JSON representation of compressed data that the pcore
    %   specification defines (the protobuf JSON format of the Data message).
    %
    %   See also pcore.fromJson, pcore.writeJson.

    arguments
        data (1,1) struct
        opts.PrettyPrint (1,1) logical = false
    end

    import pcore.internal.enumName
    import pcore.internal.json.encodeNumbers
    import pcore.internal.normalizeData
    import pcore.internal.throwWrongValue

    normalized = normalizeData(data);
    nSensors = numel(normalized.sensors);

    % jsonencode writes everything except the number arrays. They are encoded
    % separately without loss and replace their placeholder afterwards.
    placeholders = "@pcore-array-" + (0:nSensors)' + "@";
    arrayTexts = strings(nSensors + 1, 1);

    root = struct();
    if ~isempty(normalized.metadata)
        root.metadata = metadataForJson(normalized.metadata);
    end
    root.timestamps = placeholders(1);
    arrayTexts(1) = encodeNumbers(normalized.timestamps);

    sensors = cell(nSensors, 1);
    for idxSensor = 1:nSensors
        sensor = normalized.sensors(idxSensor);
        entry = struct();
        if isinteger(sensor.values)
            entry.valuesType = "intValuesContainer";
        else
            entry.valuesType = "doubleValuesContainer";
            if ~all(isfinite(sensor.values))
                throwWrongValue("The values of sensor %d must be finite.", idxSensor);
            end
        end
        entry.values = placeholders(idxSensor + 1);
        arrayTexts(idxSensor + 1) = encodeNumbers(sensor.values);

        if ~isempty(sensor.photoplethysmograph)
            type = struct();
            if ~isempty(sensor.photoplethysmograph.wavelength_nm)
                type.wavelengthNm = sensor.photoplethysmograph.wavelength_nm;
            end
            if ~isempty(sensor.photoplethysmograph.color)
                type.color = enumName("color", sensor.photoplethysmograph.color);
            end
            type.channel = sensor.photoplethysmograph.channel;
            entry.photoplethysmograph = type;
        elseif ~isempty(sensor.accelerometer)
            entry.accelerometer = struct( ...
                "type", enumName("accelerometerType", sensor.accelerometer.type), ...
                "channel", sensor.accelerometer.channel);
        elseif ~isempty(sensor.electrocardiogram)
            entry.electrocardiogram = struct("channel", sensor.electrocardiogram.channel);
        end
        sensors{idxSensor} = entry;
    end
    root.sensors = sensors;

    text = string(jsonencode(root, PrettyPrint=opts.PrettyPrint));
    for idxArray = 1:nSensors + 1
        text = replace(text, """" + placeholders(idxArray) + """", arrayTexts(idxArray));
    end
end

function metadata = metadataForJson(metadataPb)
    %METADATAFORJSON  Metadata with lowerCamelCase names and without unset fields.

    arguments
        metadataPb (1,1) struct
    end

    metadata = struct();
    metadata.timezoneOffsetMin = metadataPb.timezone_offset_min;
    if ~isempty(metadataPb.pcore_version)
        metadata.pcoreVersion = metadataPb.pcore_version;
    end
    if ~isempty(metadataPb.device)
        device = struct();
        device.name = metadataPb.device.name;
        device.manufacturer = metadataPb.device.manufacturer;
        device.id = metadataPb.device.id;
        if ~isempty(metadataPb.device.firmware_version)
            device.firmwareVersion = metadataPb.device.firmware_version;
        end
        metadata.device = device;
    end
end
