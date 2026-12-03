function values = toInt64(decoded, name)
    %TOINT64  Convert a decoded JSON number or array to an int64 column.
    %
    %   values = toInt64(decoded, name) converts a value returned by decode. It
    %   accepts numbers, the marked text of long integers and cell arrays of
    %   both. Fractions and integers beyond int64 throw
    %   pcore:validation:wrongValue. NAME describes the value in the message.
    %
    %   See also pcore.internal.json.decode.

    arguments
        decoded
        name (1,1) string
    end

    import pcore.internal.castInteger
    import pcore.internal.throwWrongValue

    if isempty(decoded)
        values = zeros(0, 1, "int64");
    elseif isnumeric(decoded)
        values = castInteger(decoded(:), "int64", name);
    elseif iscell(decoded)
        values = zeros(numel(decoded), 1, "int64");
        for idxValue = 1:numel(decoded)
            values(idxValue) = scalarToInt64(decoded{idxValue}, name);
        end
    elseif ischar(decoded) || isstring(decoded)
        values = scalarToInt64(decoded, name);
    else
        throwWrongValue("%s must be an integer or a list of integers.", name);
    end
end

function value = scalarToInt64(decoded, name)
    %SCALARTOINT64  Convert one decoded JSON number to int64.

    arguments
        decoded
        name (1,1) string
    end

    import pcore.internal.castInteger
    import pcore.internal.throwWrongValue

    marker = "@pcore-int64:";
    if isnumeric(decoded) && isscalar(decoded)
        value = castInteger(decoded, "int64", name);
    elseif (ischar(decoded) || isstring(decoded)) && startsWith(string(decoded), marker)
        digits = extractAfter(string(decoded), strlength(marker));
        value = sscanf(digits, "%ld");
        % sscanf saturates, so the number must read back unchanged.
        if ~isscalar(value) || compose("%d", value) ~= digits
            throwWrongValue("%s contains %s, which does not fit into int64.", name, digits);
        end
    else
        throwWrongValue("%s must only contain integers.", name);
    end
end
