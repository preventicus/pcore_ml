function name = sensorName(sensor, idxSensor)
    %SENSORNAME  Short name of a sensor for table variables.
    %
    %   name = sensorName(sensor, idxSensor) returns a name built from the
    %   sensor type of a normalized sensor and its channel:
    %     ppg_green_0   camera-based PPG, green channel, channel 0
    %     ppg_530nm_1   LED-based PPG with 530 nm, channel 1
    %     acc_x_0       accelerometer, x coordinate (also y, z and norm)
    %     ecg_2         electrocardiogram, channel 2
    %   A sensor without sensor type is named sensor_<idxSensor>.
    %
    %   pcore.internal.sensorFromName is the inverse.

    arguments
        sensor (1,1) struct
        idxSensor (1,1) double
    end

    import pcore.internal.enumName

    if ~isempty(sensor.photoplethysmograph)
        ppg = sensor.photoplethysmograph;
        if ~isempty(ppg.color)
            light = lower(enumName("color", ppg.color)) + "_";
        elseif ~isempty(ppg.wavelength_nm)
            light = ppg.wavelength_nm + "nm_";
        else
            light = "";
        end
        name = "ppg_" + light + ppg.channel;
    elseif ~isempty(sensor.accelerometer)
        axisNames = ["unspecified", "x", "y", "z", "norm"];
        idxAxis = double(sensor.accelerometer.type) + 1;
        % A number of a newer version has no name; it may also be negative.
        if idxAxis >= 1 && idxAxis <= numel(axisNames)
            axisName = axisNames(idxAxis);
        else
            axisName = "type" + sensor.accelerometer.type;
        end
        name = "acc_" + axisName + "_" + sensor.accelerometer.channel;
    elseif ~isempty(sensor.electrocardiogram)
        name = "ecg_" + sensor.electrocardiogram.channel;
    else
        name = "sensor_" + idxSensor;
    end
end
