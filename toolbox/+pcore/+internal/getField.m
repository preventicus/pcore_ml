function value = getField(container, names)
    %GETFIELD  Return the first existing field of a scalar struct.
    %
    %   value = getField(container, names) returns the value of the first field
    %   of NAMES that exists in CONTAINER, or [] if none exists or CONTAINER is
    %   not a scalar struct. NAMES lists alternative spellings of one field,
    %   e.g. the name of the proto file and the lowerCamelCase name.

    arguments
        container
        names (1,:) string
    end

    value = [];
    if ~isstruct(container) || ~isscalar(container)
        return
    end
    for name = names
        if isfield(container, name)
            value = container.(name);
            return
        end
    end
end
