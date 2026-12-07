function sensor = accSensor(values, accelerometerType, opts)
    %ACCSENSOR  Create an accelerometer sensor for pcore.makeData.
    %
    %   sensor = pcore.accSensor(values, accelerometerType) describes the values
    %   of an accelerometer. ACCELEROMETERTYPE is one of
    %     "X_COORDINATE", "Y_COORDINATE", "Z_COORDINATE"
    %                                   acceleration along one axis
    %     "EUCLIDEAN_DIFFERENCES_NORM"  Euclidean norm of the differences of
    %                                   x, y and z to the previous timestamp
    %
    %   sensor = pcore.accSensor(___, Channel=channel) distinguishes several
    %   accelerometers (default 0).
    %
    %   VALUES are stored as integers if they have an integer class and as
    %   doubles if they have a floating-point class.
    %
    %   See also pcore.ppgSensor, pcore.ecgSensor, pcore.makeData.

    arguments
        values {mustBeNumeric}
        accelerometerType (1,1) string
        opts.Channel = 0
    end

    import pcore.internal.normalizeSensors
    import pcore.internal.sensorsOut

    raw = struct();
    raw.values = values;
    % The fields are assigned one by one: struct("field", value) would create
    % a struct array, or none at all, for a value that is a cell array.
    raw.accelerometer = struct();
    raw.accelerometer.type = accelerometerType;
    raw.accelerometer.channel = opts.Channel;
    sensor = sensorsOut(normalizeSensors({raw}, "decompressed"));
end
