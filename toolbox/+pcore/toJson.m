function text = toJson(data, opts)
    %TOJSON  Write pcore data as JSON text.
    %
    %   text = pcore.toJson(dataPb) returns the decompressed JSON form that the
    %   pcore libraries for TypeScript and C++ also read and write:
    %
    %     {"metadata": {...},
    %      "timestamps": [...],
    %      "sensors": [{"valuesType": "intValuesContainer", "values": [...],
    %                   "photoplethysmograph": {"color": "GREEN", "channel": 0}}]}
    %
    %   Timestamps and values are absolute. int64 values are written with all
    %   digits and double values so that they read back unchanged. An enum is
    %   written as its name without prefix ("GREEN"); a value that has no name
    %   in this version, e.g. the accelerometer type 99 of a newer one, is
    %   written as number (99), as the protobuf JSON format does.
    %
    %   text = pcore.toJson(dataPb, Form="compressed") returns the JSON
    %   representation of compressed data that the pcore specification defines:
    %   the protobuf JSON format of the Data message, which every protobuf
    %   library reads with pcore.proto. Enum values are written by name
    %   ("COLOR_GREEN"), 64-bit integers as strings, and fields with their
    %   default value are left out:
    %
    %     {"compressedTimestampsContainer": {"firstUnixTimestampMs": "1000", ...},
    %      "sensors": [{"intValuesContainer": {"values": ["5", "2"]},
    %                   "electrocardiogram": {"channel": 1}}]}
    %
    %   text = pcore.toJson(___, PrettyPrint=true) adds line breaks and
    %   indentation. In the decompressed form the number arrays stay on one
    %   line each.
    %
    %   DATAPB is compressed data (the Data message as a struct, see
    %   pcore.compress). It is validated according to the decompression rules
    %   of the pcore specification; structurally inconsistent data throws
    %   pcore:validation:invalidData, a value outside of its allowed range
    %   throws pcore:validation:wrongValue, data that needs another version of
    %   the library throws pcore:validation:unsupportedVersion. All data that
    %   may be read may be shown in both forms, also data of an older or a
    %   newer version, with its own versions.
    %
    %   JSON is a view for inspecting, debugging and testing. The only exchange
    %   format of pcore is the binary *.pcore file, see pcore.write. JSON of
    %   data of a newer version may lack fields that this library does not
    %   know and must never be saved.
    %
    %   text = pcore.toJson(data) also accepts decompressed data (see
    %   pcore.makeData) for the decompressed form and writes it without
    %   validating it against the rules of the pcore specification, so that
    %   data of files written before the channel fields existed can be written.
    %   Only non-finite double values are rejected, because JSON cannot hold
    %   them. For the compressed form, compress the data with pcore.compress.
    %
    %   See also pcore.fromJson, pcore.writeJson.

    arguments
        data (1,1) struct
        opts.Form (1,1) string {mustBeMember(opts.Form, ["decompressed", "compressed"])} = "decompressed"
        opts.PrettyPrint (1,1) logical = false
    end

    import pcore.decompress
    import pcore.internal.isCompressedForm
    import pcore.internal.json.encodeNumbers
    import pcore.internal.normalizeData
    import pcore.internal.throwWrongValue
    import pcore.internal.toDataPb

    if opts.Form == "compressed"
        text = pcore.pb.Data.toJson(toDataPb(data, "show"), PrettyPrint=opts.PrettyPrint);
        return
    end
    if isCompressedForm(data)
        data = decompress(data);
    end

    normalized = normalizeData(data);
    nSensors = numel(normalized.sensors);

    % jsonencode writes everything except the number arrays. They are encoded
    % separately without loss and replace their placeholder afterwards.
    % The random part keeps a text of the data, e.g. a device name, from being
    % taken for a placeholder.
    [~, token] = fileparts(tempname);
    placeholders = "@pcore-" + token + "-" + (0:nSensors)' + "@";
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
            sensorType = struct();
            if ~isempty(sensor.photoplethysmograph.wavelength_nm)
                sensorType.wavelengthNm = sensor.photoplethysmograph.wavelength_nm;
            end
            if ~isempty(sensor.photoplethysmograph.color)
                sensorType.color = enumForJson("color", sensor.photoplethysmograph.color);
            end
            sensorType.channel = sensor.photoplethysmograph.channel;
            entry.photoplethysmograph = sensorType;
        elseif ~isempty(sensor.accelerometer)
            entry.accelerometer = struct( ...
                "type", enumForJson("accelerometerType", sensor.accelerometer.type), ...
                "channel", sensor.accelerometer.channel);
        elseif ~isempty(sensor.electrocardiogram)
            entry.electrocardiogram = struct("channel", sensor.electrocardiogram.channel);
        end
        sensors{idxSensor} = entry;
    end
    root.sensors = sensors;

    % The placeholders stand in the text in the order of their numbers. The
    % text is cut at all of them and joined once, because every single
    % replacement would copy the whole text, which can be very large.
    frame = split(string(jsonencode(root, PrettyPrint=opts.PrettyPrint)), """" + placeholders + """");
    text = join(reshape([frame(1:end-1)'; arrayTexts'], 1, []), "") + frame(end);
end

function value = enumForJson(kind, number)
    %ENUMFORJSON  Name of an enum value, or its number if it has no name.
    %   The other pcore libraries read text only as a name, so the text of a
    %   number would be an unknown name for them.

    arguments
        kind (1,1) string
        number (1,1) int32
    end

    import pcore.internal.enumName

    [value, isKnown] = enumName(kind, number);
    if ~isKnown
        value = number;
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
    if ~isempty(metadataPb.min_reader_version)
        metadata.minReaderVersion = metadataPb.min_reader_version;
    end
end
