function sensors = sensorsOut(normalized)
    %SENSORSOUT  Convert normalized sensors to the decompressed form.
    %
    %   sensors = sensorsOut(normalized) returns a column struct array with the
    %   fields
    %     values               int64 or double column
    %     photoplethysmograph  [] or struct(wavelengthNm, color, channel)
    %     accelerometer        [] or struct(type, channel)
    %     electrocardiogram    [] or struct(channel)
    %   Enums are names without prefix, e.g. "GREEN" or "X_COORDINATE". Of
    %   wavelengthNm and color, the one that is not set is [].
    %
    %   See also pcore.internal.normalizeSensors.

    arguments
        normalized (:,1) struct
    end

    import pcore.internal.enumName

    template = struct("values", [], "photoplethysmograph", [], "accelerometer", [], ...
        "electrocardiogram", []);
    nSensors = numel(normalized);
    sensors = repmat(template, nSensors, 1);
    for idxSensor = 1:nSensors
        sensor = normalized(idxSensor);
        sensors(idxSensor).values = sensor.values;
        if ~isempty(sensor.photoplethysmograph)
            sensorType = struct("wavelengthNm", sensor.photoplethysmograph.wavelength_nm, "color", [], ...
                "channel", sensor.photoplethysmograph.channel);
            if ~isempty(sensor.photoplethysmograph.color)
                sensorType.color = enumName("color", sensor.photoplethysmograph.color);
            end
            sensors(idxSensor).photoplethysmograph = sensorType;
        elseif ~isempty(sensor.accelerometer)
            sensors(idxSensor).accelerometer = struct( ...
                "type", enumName("accelerometerType", sensor.accelerometer.type), ...
                "channel", sensor.accelerometer.channel);
        elseif ~isempty(sensor.electrocardiogram)
            sensors(idxSensor).electrocardiogram = struct("channel", sensor.electrocardiogram.channel);
        end
    end
end
