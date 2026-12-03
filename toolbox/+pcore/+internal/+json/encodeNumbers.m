function text = encodeNumbers(values)
    %ENCODENUMBERS  Encode a numeric column as JSON array without loss.
    %
    %   text = encodeNumbers(values) returns e.g. "[1,2,3]". int64 values are
    %   written with all digits. double values are written with 15 significant
    %   digits if that reproduces them exactly, otherwise with 17, so that they
    %   read back unchanged. The values must be finite.

    arguments
        values (:,1) {mustBeNumeric}
    end

    if isempty(values)
        text = "[]";
        return
    end
    if isinteger(values)
        % sprintf is much faster than compose and join for millions of values.
        list = sprintf("%d,", values);
        text = "[" + extractBefore(list, strlength(list)) + "]";
    else
        texts = compose("%.15g", values);
        isInexact = double(texts) ~= values;
        texts(isInexact) = compose("%.17g", values(isInexact));
        text = "[" + join(texts, ",") + "]";
    end
end
