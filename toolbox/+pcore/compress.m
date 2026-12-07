function dataPb = compress(data)
    %COMPRESS  Convert decompressed data into the Data message of pcore.
    %
    %   dataPb = pcore.compress(data) validates DATA according to the
    %   compression rules of the pcore specification and returns the compressed
    %   Data message as a struct with the field names of pcore.proto:
    %
    %     metadata                         timezone_offset_min, pcore_version, device,
    %                                      min_reader_version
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
    %   are. Whatever DATA contains there, metadata.pcore_version is set to
    %   pcore.specVersion and metadata.min_reader_version to the oldest version
    %   whose libraries read the result (2.1.0). Every message
    %   also has the field unknownFields of the generated protobuf code, so the
    %   struct equals the one that pcore.decode reads from a file.
    %
    %   DATA is a struct as returned by pcore.makeData or pcore.decompress. A
    %   sensor holds integer values if its values have an integer class and
    %   double values if they have a floating-point class.
    %
    %   Data whose metadata.pcoreVersion has another major number or a higher
    %   minor number than pcore.specVersion throws
    %   pcore:validation:unsupportedVersion, before anything else is checked:
    %   data of a newer version can be read, but only a library of that
    %   version saves it again. A version that is missing or 0.0.0 counts as
    %   2.0.0. Structurally inconsistent data, and data that is compressed
    %   already, throws pcore:validation:invalidData, a value outside of its
    %   allowed range throws pcore:validation:wrongValue.
    %
    %   Example
    %     sensor = pcore.ppgSensor(int64([38763; 38771; 38780]), Color="GREEN");
    %     data = pcore.makeData([1675732789987; 1675732790027; 1675732790067], sensor);
    %     dataPb = pcore.compress(data);
    %
    %   See also pcore.decompress, pcore.write, pcore.makeData, pcore.validate.

    arguments
        data (1,1) struct
    end

    import pcore.internal.dataPbOut
    import pcore.internal.isCompressedForm
    import pcore.internal.minReaderVersion
    import pcore.internal.normalizeData
    import pcore.internal.throwInvalidData
    import pcore.internal.validateDecompressed
    import pcore.specVersion

    if isCompressedForm(data)
        throwInvalidData("The data must be decompressed data. Convert compressed data with pcore.decompress first.");
    end
    normalized = normalizeData(data);
    % Rules 5 and 6 need the compressed timestamps and values, so the
    % validation returns them instead of computing them a second time here.
    [container, compressedValues] = validateDecompressed(normalized);

    metadata = normalized.metadata;
    if isempty(metadata)
        metadata = struct("timezone_offset_min", int32(0), "pcore_version", [], "device", [], ...
            "min_reader_version", []);
    end
    metadata.pcore_version = specVersion();
    metadata.min_reader_version = minReaderVersion();

    sensors = normalized.sensors;
    for idxSensor = 1:numel(sensors)
        if isinteger(sensors(idxSensor).values)
            sensors(idxSensor).values = compressedValues{idxSensor};
        end
    end

    compressed = struct();
    compressed.metadata = metadata;
    compressed.container = container;
    compressed.sensors = sensors;
    dataPb = dataPbOut(compressed);
end
