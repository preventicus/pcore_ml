function sensor = sensorFromName(name)
    %SENSORFROMNAME  Sensor type described by a name of sensorName.
    %
    %   sensor = sensorFromName(name) returns a struct with the sensor type
    %   field that NAME describes, e.g. photoplethysmograph for "ppg_green_0".
    %   The struct has no fields if NAME does not follow the naming of
    %   sensorName.
    %
    %   See also pcore.internal.sensorName.

    arguments
        name (1,1) string
    end

    sensor = struct();
    tokens = regexp(name, "^ppg_(green|red|blue)_(\d+)$", "tokens", "once");
    if ~isempty(tokens)
        sensor.photoplethysmograph = struct("color", upper(tokens(1)), "channel", double(tokens(2)));
        return
    end
    tokens = regexp(name, "^ppg_(\d+)nm_(\d+)$", "tokens", "once");
    if ~isempty(tokens)
        sensor.photoplethysmograph = struct("wavelengthNm", double(tokens(1)), "channel", double(tokens(2)));
        return
    end
    tokens = regexp(name, "^acc_(x|y|z|norm)_(\d+)$", "tokens", "once");
    if ~isempty(tokens)
        typeNames = dictionary(["x", "y", "z", "norm"], ...
            ["X_COORDINATE", "Y_COORDINATE", "Z_COORDINATE", "EUCLIDEAN_DIFFERENCES_NORM"]);
        sensor.accelerometer = struct("type", typeNames(tokens(1)), "channel", double(tokens(2)));
        return
    end
    tokens = regexp(name, "^ecg_(\d+)$", "tokens", "once");
    if ~isempty(tokens)
        sensor.electrocardiogram = struct("channel", double(tokens(1)));
    end
end
