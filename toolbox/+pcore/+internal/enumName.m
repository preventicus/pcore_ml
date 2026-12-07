function [name, isKnown] = enumName(kind, number)
    %ENUMNAME  Convert the number of a proto enum to its name without prefix.
    %
    %   name = enumName(kind, number) returns e.g. "GREEN" for the color 1.
    %   A number that has no name in this version is returned as text of the
    %   number ("99"), so that it survives a round trip through the structs of
    %   decompressed data, see enumNumber.
    %
    %   [name, isKnown] = enumName(kind, number) also tells whether the number
    %   has a name. JSON holds a number without name as number, not as text,
    %   see pcore.toJson.
    %
    %   See also pcore.internal.enumNumber, pcore.internal.enumNames.

    arguments
        kind (1,1) string
        number (1,1) int32
    end

    import pcore.internal.enumNames

    names = enumNames(kind);
    idxName = double(number) + 1;
    isKnown = idxName >= 1 && idxName <= numel(names);
    if isKnown
        name = names(idxName);
    else
        name = string(number);
    end
end
