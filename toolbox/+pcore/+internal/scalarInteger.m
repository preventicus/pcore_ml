function converted = scalarInteger(value, className, name, default)
    %SCALARINTEGER  Convert a value to an integer scalar without rounding.
    %
    %   converted = scalarInteger(value, className, name, default) converts
    %   VALUE to a scalar of the integer class CLASSNAME. An empty VALUE yields
    %   DEFAULT, which may be [] to mark an unset field.
    %
    %   See also pcore.internal.castInteger.

    arguments
        value
        className (1,1) string
        name (1,1) string
        default
    end

    import pcore.internal.castInteger
    import pcore.internal.throwInvalidData

    if isempty(value)
        if isempty(default)
            converted = [];
        else
            converted = cast(default, className);
        end
        return
    end
    converted = castInteger(value, className, name);
    if ~isscalar(converted)
        throwInvalidData("%s must be a scalar.", name);
    end
end
