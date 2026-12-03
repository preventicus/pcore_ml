function values = toDouble(decoded, name)
    %TODOUBLE  Convert a decoded JSON number or array to a double column.
    %
    %   values = toDouble(decoded, name) converts a value returned by decode. It
    %   accepts numbers, the marked text of long integers and cell arrays of
    %   both. NAME describes the value in the error message.
    %
    %   See also pcore.internal.json.decode.

    arguments
        decoded
        name (1,1) string
    end

    import pcore.internal.throwWrongValue

    marker = "@pcore-int64:";
    if isempty(decoded)
        values = zeros(0, 1);
    elseif isnumeric(decoded)
        values = double(decoded(:));
    elseif iscell(decoded)
        values = zeros(numel(decoded), 1);
        for idxValue = 1:numel(decoded)
            element = decoded{idxValue};
            if isnumeric(element) && isscalar(element)
                values(idxValue) = double(element);
            elseif ischar(element) && startsWith(element, marker)
                values(idxValue) = double(extractAfter(string(element), strlength(marker)));
            else
                throwWrongValue("%s must only contain numbers.", name);
            end
        end
    elseif (ischar(decoded) || isstring(decoded)) && startsWith(string(decoded), marker)
        values = double(extractAfter(string(decoded), strlength(marker)));
    else
        throwWrongValue("%s must be a number or a list of numbers.", name);
    end
end
