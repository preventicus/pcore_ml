function throwUnsupportedVersion(message, formatArgs)
    %THROWUNSUPPORTEDVERSION  Throw the error for data that needs another version.
    %
    %   throwUnsupportedVersion(message, A1, ..., An) throws the error
    %   pcore:validation:unsupportedVersion as if it came from the calling
    %   function. The message is a format specification like in error.
    %
    %   It corresponds to the UnsupportedVersionException of the pcore
    %   specification: the data itself may be valid, the remedy is another
    %   version of the library.
    %
    %   See also pcore.internal.throwInvalidData, pcore.internal.throwWrongValue.

    arguments
        message (1,1) string
    end
    arguments (Repeating)
        formatArgs
    end

    throwAsCaller(MException("pcore:validation:unsupportedVersion", message, formatArgs{:}));
end
