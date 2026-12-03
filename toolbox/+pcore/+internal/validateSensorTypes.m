function validateSensorTypes(sensors, isCompression)
    %VALIDATESENSORTYPES  Check the sensor type rules of the pcore specification.
    %
    %   validateSensorTypes(sensors, isCompression) checks normalized sensors in
    %   the order of the specification:
    %     9.  every sensor has a sensor type          (only when compressing)
    %     10. no two sensors have the same identification (only when compressing)
    %     11. every photoplethysmograph has a light
    %     12. every sensor type has allowed values
    %   Rules 9 to 11 throw pcore:validation:invalidData, rule 12 throws
    %   pcore:validation:wrongValue.
    %
    %   Rules 9 and 10 are skipped when decompressing, so that files written
    %   before the channel fields existed can still be read.
    %
    %   The limits of rule 12 are those of pcore.proto: a wavelength of
    %   350..1000 nm and an ECG channel of at most 22.

    arguments
        sensors (:,1) struct
        isCompression (1,1) logical
    end

    import pcore.internal.throwInvalidData
    import pcore.internal.throwWrongValue

    nSensors = numel(sensors);

    if isCompression
        identifications = strings(nSensors, 1);
        for idxSensor = 1:nSensors
            identifications(idxSensor) = identify(sensors(idxSensor));
            if identifications(idxSensor) == ""
                throwInvalidData("Sensor %d has no sensor type.", idxSensor);
            end
        end
        [~, idxFirst] = unique(identifications, "stable");
        if numel(idxFirst) < nSensors
            idxDuplicate = find(~ismember(1:nSensors, idxFirst), 1);
            throwInvalidData("Sensor %d has the same identification as another sensor: %s.", ...
                idxDuplicate, identifications(idxDuplicate));
        end
    end

    for idxSensor = 1:nSensors
        ppg = sensors(idxSensor).photoplethysmograph;
        if ~isempty(ppg) && isempty(ppg.wavelength_nm) && isempty(ppg.color)
            throwInvalidData("The photoplethysmograph of sensor %d has no light.", idxSensor);
        end
    end

    for idxSensor = 1:nSensors
        sensor = sensors(idxSensor);
        if ~isempty(sensor.photoplethysmograph)
            ppg = sensor.photoplethysmograph;
            % Colors 1..3 are COLOR_GREEN, COLOR_RED and COLOR_BLUE.
            if ~isempty(ppg.color) && (ppg.color < 1 || ppg.color > 3)
                throwWrongValue("The color of sensor %d must be red, green or blue.", idxSensor);
            end
            if ~isempty(ppg.wavelength_nm) && (ppg.wavelength_nm < 350 || ppg.wavelength_nm > 1000)
                throwWrongValue("The wavelength of sensor %d is %d nm, but must be between 350 and 1000.", ...
                    idxSensor, ppg.wavelength_nm);
            end
        elseif ~isempty(sensor.accelerometer)
            if sensor.accelerometer.type == 0
                throwWrongValue("The accelerometer type of sensor %d is unspecified.", idxSensor);
            end
        elseif ~isempty(sensor.electrocardiogram)
            if sensor.electrocardiogram.channel > 22
                throwWrongValue("The ECG channel of sensor %d is %d, but must be at most 22.", ...
                    idxSensor, sensor.electrocardiogram.channel);
            end
        end
    end
end

function identification = identify(sensor)
    %IDENTIFY  Text that identifies a sensor by its type and all type fields.
    %   The result is "" for a sensor without sensor type.

    arguments
        sensor (1,1) struct
    end

    if ~isempty(sensor.photoplethysmograph)
        ppg = sensor.photoplethysmograph;
        % An unset light is [], which string turns into an empty array.
        color = "none";
        wavelengthNm = "none";
        if ~isempty(ppg.color)
            color = string(ppg.color);
        end
        if ~isempty(ppg.wavelength_nm)
            wavelengthNm = string(ppg.wavelength_nm);
        end
        identification = "photoplethysmograph(color=" + color + ", wavelengthNm=" + wavelengthNm ...
            + ", channel=" + ppg.channel + ")";
    elseif ~isempty(sensor.accelerometer)
        identification = "accelerometer(type=" + sensor.accelerometer.type ...
            + ", channel=" + sensor.accelerometer.channel + ")";
    elseif ~isempty(sensor.electrocardiogram)
        identification = "electrocardiogram(channel=" + sensor.electrocardiogram.channel + ")";
    else
        identification = "";
    end
end
