function sensor = ppgSensor(values, opts)
    %PPGSENSOR  Create a photoplethysmograph sensor for pcore.makeData.
    %
    %   sensor = pcore.ppgSensor(values, Color=color) describes a camera-based
    %   PPG, e.g. of a smartphone camera. COLOR is "RED", "GREEN" or "BLUE".
    %
    %   sensor = pcore.ppgSensor(values, WavelengthNm=wavelengthNm) describes an
    %   LED-based PPG, e.g. of a wearable. The wavelength of the LED must be
    %   between 350 and 1000 nm.
    %
    %   sensor = pcore.ppgSensor(___, Channel=channel) distinguishes several
    %   photodiodes or measurement sites with the same light (default 0).
    %
    %   VALUES are stored as integers if they have an integer class and as
    %   doubles if they have a floating-point class. Integer values compress
    %   much better; convert them with int64 if they arrive as doubles.
    %
    %   See also pcore.accSensor, pcore.ecgSensor, pcore.makeData.

    arguments
        values {mustBeNumeric}
        opts.Color = []
        opts.WavelengthNm = []
        opts.Channel = 0
    end

    import pcore.internal.normalizeSensors
    import pcore.internal.sensorsOut

    raw = struct();
    raw.values = values;
    % The fields are assigned one by one: struct("field", value) would create
    % a struct array, or none at all, for a value that is a cell array.
    raw.photoplethysmograph = struct();
    raw.photoplethysmograph.color = opts.Color;
    raw.photoplethysmograph.wavelengthNm = opts.WavelengthNm;
    raw.photoplethysmograph.channel = opts.Channel;
    sensor = sensorsOut(normalizeSensors({raw}, "decompressed"));
end
