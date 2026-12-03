function validateTimezoneOffset(metadataPb)
    %VALIDATETIMEZONEOFFSET  Check the range of timezone_offset_min.
    %
    %   validateTimezoneOffset(metadataPb) throws pcore:validation:wrongValue
    %   if the offset of the normalized metadata is outside of -720..840
    %   minutes (UTC-12:00 to UTC+14:00), the range given in pcore.proto.
    %   Missing metadata is valid.

    arguments
        metadataPb
    end

    import pcore.internal.throwWrongValue

    if isempty(metadataPb)
        return
    end
    offsetMin = metadataPb.timezone_offset_min;
    if offsetMin < -720 || offsetMin > 840
        throwWrongValue("timezone_offset_min is %d, but must be between -720 and 840.", offsetMin);
    end
end
