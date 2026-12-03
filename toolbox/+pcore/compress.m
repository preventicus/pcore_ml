function dataPb = compress(data)
    %COMPRESS  Convert decompressed data into the Data message of pcore.
    %
    %   dataPb = pcore.compress(data) validates DATA according to the
    %   compression rules of the pcore specification and returns the compressed
    %   Data message as a struct with the field names of pcore.proto:
    %
    %     metadata                         timezone_offset_min, pcore_version, device
    %     compressed_timestamps_container  first_unix_timestamp_ms (uint64),
    %                                      outer_sections_durations_ms,
    %                                      inner_sections_durations_ms,
    %                                      sections_sizes (uint32 columns)
    %     sensors                          column struct array with
    %                                      int_values_container or
    %                                      double_values_container, and
    %                                      photoplethysmograph, accelerometer or
    %                                      electrocardiogram
    %
    %   Fields that are not set are []. Enums are int32 numbers. Integer values
    %   are stored as differences to their predecessor, double values as they
    %   are. metadata.pcore_version is set to pcore.specVersion.
    %
    %   DATA is a struct as returned by pcore.makeData or pcore.decompress. A
    %   sensor holds integer values if its values have an integer class and
    %   double values if they have a floating-point class.
    %
    %   Structurally inconsistent data throws pcore:validation:invalidData, a
    %   value outside of its allowed range throws pcore:validation:wrongValue.
    %
    %   Example
    %     sensor = pcore.ppgSensor(int64([38763; 38771; 38780]), Color="GREEN");
    %     data = pcore.makeData([1675732789987; 1675732790027; 1675732790067], sensor);
    %     dataPb = pcore.compress(data);
    %
    %   See also pcore.decompress, pcore.makeData, pcore.validate.

    arguments
        data (1,1) struct
    end

    import pcore.internal.compressIntValues
    import pcore.internal.compressTimestamps
    import pcore.internal.normalizeData
    import pcore.internal.validateDecompressed
    import pcore.specVersion

    normalized = normalizeData(data);
    validateDecompressed(normalized);

    metadata = normalized.metadata;
    if isempty(metadata)
        metadata = struct("timezone_offset_min", int32(0), "pcore_version", [], "device", []);
    end
    metadata.pcore_version = specVersion();

    [firstMs, outerMs, innerMs, sectionsSizes] = compressTimestamps(normalized.timestamps);
    container = struct();
    container.first_unix_timestamp_ms = uint64(firstMs);
    container.outer_sections_durations_ms = uint32(outerMs);
    container.inner_sections_durations_ms = uint32(innerMs);
    container.sections_sizes = uint32(sectionsSizes);

    template = struct("int_values_container", [], "double_values_container", [], ...
        "photoplethysmograph", [], "accelerometer", [], "electrocardiogram", []);
    nSensors = numel(normalized.sensors);
    sensors = repmat(template, nSensors, 1);
    for idxSensor = 1:nSensors
        sensor = normalized.sensors(idxSensor);
        if isinteger(sensor.values)
            sensors(idxSensor).int_values_container = struct("values", compressIntValues(sensor.values));
        else
            sensors(idxSensor).double_values_container = struct("values", sensor.values);
        end
        sensors(idxSensor).photoplethysmograph = sensor.photoplethysmograph;
        sensors(idxSensor).accelerometer = sensor.accelerometer;
        sensors(idxSensor).electrocardiogram = sensor.electrocardiogram;
    end

    dataPb = struct();
    dataPb.metadata = metadata;
    dataPb.compressed_timestamps_container = container;
    dataPb.sensors = sensors;
end
