function dataPb = dataPbOut(normalized)
    %DATAPBOUT  Convert normalized compressed data to the Data message.
    %
    %   dataPb = dataPbOut(normalized) returns the Data message of pcore.proto
    %   as the struct that pcore.pb.Data.decode returns for the same content:
    %   all fields of every message including unknownFields, [] for fields that
    %   are not set, columns for repeated fields.
    %
    %   NORMALIZED has the form that normalizeDataPb returns: metadata in the
    %   protobuf form or [], the container with integer values or [], and sensors
    %   with compressed values. The durations and sizes must fit into uint32
    %   and the first timestamp must not be negative, which normalizeDataPb and
    %   validateDecompressed guarantee.
    %
    %   See also pcore.internal.normalizeDataPb, pcore.compress.

    arguments
        normalized (1,1) struct
    end

    dataPb = pcore.pb.Data.new();
    dataPb.metadata = metadataMessage(normalized.metadata);

    if ~isempty(normalized.container)
        container = pcore.pb.Data.CompressedTimestampsContainer.new();
        container.first_unix_timestamp_ms = uint64(normalized.container.firstMs);
        container.outer_sections_durations_ms = uint32(normalized.container.outerMs);
        container.inner_sections_durations_ms = uint32(normalized.container.innerMs);
        container.sections_sizes = uint32(normalized.container.sectionsSizes);
        dataPb.compressed_timestamps_container = container;
    end

    nSensors = numel(normalized.sensors);
    sensors = repmat(pcore.pb.Data.Sensor.new(), nSensors, 1);
    for idxSensor = 1:nSensors
        sensor = normalized.sensors(idxSensor);
        if isinteger(sensor.values)
            valuesContainer = pcore.pb.Data.Sensor.IntValuesContainer.new();
            valuesContainer.values = sensor.values;
            sensors(idxSensor).int_values_container = valuesContainer;
        else
            valuesContainer = pcore.pb.Data.Sensor.DoubleValuesContainer.new();
            valuesContainer.values = sensor.values;
            sensors(idxSensor).double_values_container = valuesContainer;
        end
        sensors(idxSensor).photoplethysmograph = ...
            fillMessage(pcore.pb.Data.Sensor.Photoplethysmograph.new(), sensor.photoplethysmograph);
        sensors(idxSensor).accelerometer = ...
            fillMessage(pcore.pb.Data.Sensor.Accelerometer.new(), sensor.accelerometer);
        sensors(idxSensor).electrocardiogram = ...
            fillMessage(pcore.pb.Data.Sensor.Electrocardiogram.new(), sensor.electrocardiogram);
    end
    dataPb.sensors = sensors;
end

function message = metadataMessage(metadata)
    %METADATAMESSAGE  Metadata message of normalized metadata, or [].

    arguments
        metadata
    end

    message = [];
    if isempty(metadata)
        return
    end
    message = pcore.pb.Data.Metadata.new();
    message.timezone_offset_min = metadata.timezone_offset_min;
    message.pcore_version = fillMessage(pcore.pb.Version.new(), metadata.pcore_version);
    if ~isempty(metadata.device)
        device = fillMessage(pcore.pb.Data.Metadata.Device.new(), ...
            rmfield(metadata.device, "firmware_version"));
        device.firmware_version = fillMessage(pcore.pb.Version.new(), metadata.device.firmware_version);
        message.device = device;
    end
    message.min_reader_version = fillMessage(pcore.pb.Version.new(), metadata.min_reader_version);
end

function message = fillMessage(message, fields)
    %FILLMESSAGE  Copy the fields of a struct into a message, or return [].
    %
    %   message = fillMessage(message, fields) returns MESSAGE with the values
    %   of FIELDS, whose field names are those of the proto file. If FIELDS is
    %   empty, the message is not set and the result is [].

    arguments
        message (1,1) struct
        fields
    end

    if isempty(fields)
        message = [];
        return
    end
    for name = string(fieldnames(fields))'
        message.(name) = fields.(name);
    end
end
