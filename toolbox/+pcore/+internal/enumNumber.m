function number = enumNumber(kind, value)
    %ENUMNUMBER  Convert an enum name or number to the number of the proto enum.
    %
    %   number = enumNumber(kind, value) returns the int32 number of the enum
    %   KIND. VALUE is a number or a name with or without the prefix of the
    %   proto file, e.g. "GREEN" or "COLOR_GREEN". An unknown name throws
    %   pcore:validation:wrongValue.
    %
    %   See also pcore.internal.enumName, pcore.internal.enumNames.

    arguments
        kind (1,1) string
        value
    end

    import pcore.internal.enumNames
    import pcore.internal.scalarInteger
    import pcore.internal.throwWrongValue

    if isnumeric(value)
        number = scalarInteger(value, "int32", kind, 0);
        return
    end
    isText = (ischar(value) && (isrow(value) || isempty(value))) || (isstring(value) && isscalar(value));
    if ~isText
        throwWrongValue("The %s must be a name or a number.", kind);
    end

    [names, prefix] = enumNames(kind);
    name = upper(strip(string(value)));
    if startsWith(name, prefix)
        name = extractAfter(name, strlength(prefix));
    end
    idxName = find(names == name, 1);
    if ~isempty(idxName)
        number = int32(idxName - 1);
    elseif ~isempty(regexp(name, "^\d+$", "once"))
        % Unknown enum numbers are kept as text of the number, see enumName.
        number = scalarInteger(double(name), "int32", kind, 0);
    else
        throwWrongValue("Unknown %s ""%s"".", kind, string(value));
    end
end
