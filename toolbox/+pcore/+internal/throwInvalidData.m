function throwInvalidData(message, formatArgs)
    %THROWINVALIDDATA  Throw the error for structurally inconsistent data.
    %
    %   throwInvalidData(message, A1, ..., An) throws the error
    %   pcore:validation:invalidData as if it came from the calling function.
    %   The message is a format specification like in error.
    %
    %   It corresponds to the InvalidDataException of the pcore specification.
    %
    %   See also pcore.internal.throwWrongValue.

    arguments
        message (1,1) string
    end
    arguments (Repeating)
        formatArgs
    end

    import pcore.internal.invalidDataError

    throwAsCaller(invalidDataError(message, formatArgs{:}));
end
