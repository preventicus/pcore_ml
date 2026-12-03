function sensor = accSensor(values, type, opts)
    %ACCSENSOR  Create an accelerometer sensor for pcore.makeData.
    %
    %   sensor = pcore.accSensor(values, type) describes the values of an
    %   accelerometer. TYPE is one of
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
        type (1,1) string
        opts.Channel = 0
    end

    import pcore.internal.normalizeSensors
    import pcore.internal.sensorsOut

    raw = struct();
    raw.values = values;
    raw.accelerometer = struct("type", type, "channel", opts.Channel);
    sensor = sensorsOut(normalizeSensors({raw}, "decompressed"));
end
