function converted = castInteger(value, className, name)
    %CASTINTEGER  Convert a numeric array to an integer class without rounding.
    %
    %   converted = castInteger(value, className, name) converts VALUE to the
    %   integer class CLASSNAME. Unlike cast, it throws
    %   pcore:validation:wrongValue if a value has a fraction, is not finite or
    %   does not fit into the class, instead of rounding or saturating it. NAME
    %   describes the value in the error message.

    arguments
        value
        className (1,1) string
        name (1,1) string
    end

    import pcore.internal.throwWrongValue

    if isa(value, className)
        converted = value;
        return
    end
    if ~(isnumeric(value) || islogical(value)) || ~isreal(value)
        throwWrongValue("%s must be a real number, but is of class %s.", name, class(value));
    end

    if isfloat(value)
        if ~all(isfinite(value), "all") || any(value ~= fix(value), "all")
            throwWrongValue("%s must only contain integers.", name);
        end
        % The upper limit is exclusive, because intmax of a 64-bit class is
        % rounded up to the next power of two when it is converted to double.
        lowerLimit = double(intmin(className));
        upperLimitExclusive = double(intmax(className)) + 1;
        if any(value < lowerLimit | value >= upperLimitExclusive, "all")
            throwWrongValue("%s does not fit into %s.", name, className);
        end
        converted = cast(value, className);
    else
        % Integer classes saturate when they are converted, so a value that does
        % not survive the round trip was out of range.
        converted = cast(value, className);
        if ~islogical(value) && any(cast(converted, class(value)) ~= value, "all")
            throwWrongValue("%s does not fit into %s.", name, className);
        end
    end
end
