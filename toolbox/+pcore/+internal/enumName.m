function name = enumName(kind, number)
    %ENUMNAME  Convert the number of a proto enum to its name without prefix.
    %
    %   name = enumName(kind, number) returns e.g. "GREEN" for the color 1.
    %   Numbers that are unknown to this version are returned as text of the
    %   number, so that they survive a round trip.
    %
    %   See also pcore.internal.enumNumber, pcore.internal.enumNames.

    arguments
        kind (1,1) string
        number (1,1) int32
    end

    import pcore.internal.enumNames

    names = enumNames(kind);
    idxName = double(number) + 1;
    if idxName >= 1 && idxName <= numel(names)
        name = names(idxName);
    else
        name = string(number);
    end
end
