function isCompressed = isCompressedForm(data)
    %ISCOMPRESSEDFORM  True if a struct has the form of the Data message.
    %
    %   isCompressed = isCompressedForm(data) distinguishes compressed data (the
    %   Data message of pcore.proto as a struct) from decompressed data by the
    %   compressed_timestamps_container or, if it is missing, by the values
    %   containers of the sensors.

    arguments
        data (1,1) struct
    end

    containerNames = ["compressed_timestamps_container", "compressedTimestampsContainer"];
    valuesNames = ["int_values_container", "double_values_container", ...
        "intValuesContainer", "doubleValuesContainer"];
    isCompressed = any(isfield(data, containerNames));
    if ~isCompressed && isfield(data, "sensors")
        sensors = data.sensors;
        if iscell(sensors) && ~isempty(sensors)
            sensors = sensors{1};
        end
        isCompressed = isstruct(sensors) && any(isfield(sensors, valuesNames));
    end
end
