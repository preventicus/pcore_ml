function sensor = ecgSensor(values, opts)
    %ECGSENSOR  Create an electrocardiogram sensor for pcore.makeData.
    %
    %   sensor = pcore.ecgSensor(values) describes the values of ECG channel 0.
    %
    %   sensor = pcore.ecgSensor(values, Channel=channel) sets the ECG channel
    %   (lead), which must be between 0 and 22.
    %
    %   VALUES are stored as integers if they have an integer class and as
    %   doubles if they have a floating-point class.
    %
    %   See also pcore.ppgSensor, pcore.accSensor, pcore.makeData.

    arguments
        values {mustBeNumeric}
        opts.Channel = 0
    end

    import pcore.internal.normalizeSensors
    import pcore.internal.sensorsOut

    raw = struct();
    raw.values = values;
    raw.electrocardiogram = struct("channel", opts.Channel);
    sensor = sensorsOut(normalizeSensors({raw}, "decompressed"));
end
