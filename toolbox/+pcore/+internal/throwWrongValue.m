function throwWrongValue(message, formatArgs)
    %THROWWRONGVALUE  Throw the error for a value outside of its allowed range.
    %
    %   throwWrongValue(message, A1, ..., An) throws the error
    %   pcore:validation:wrongValue as if it came from the calling function.
    %   The message is a format specification like in error.
    %
    %   It corresponds to the WrongValueException of the pcore specification.
    %
    %   See also pcore.internal.throwInvalidData.

    arguments
        message (1,1) string
    end
    arguments (Repeating)
        formatArgs
    end

    throwAsCaller(MException("pcore:validation:wrongValue", message, formatArgs{:}));
end
