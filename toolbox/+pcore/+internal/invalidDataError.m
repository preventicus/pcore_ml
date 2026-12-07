function exception = invalidDataError(message, formatArgs)
    %INVALIDDATAERROR  Create the error for structurally inconsistent data.
    %
    %   exception = invalidDataError(message, A1, ..., An) returns the
    %   MException with the identifier pcore:validation:invalidData. The
    %   message is a format specification like in error.
    %
    %   Use throwInvalidData wherever possible. This function is for helpers
    %   that throw as their caller themselves, e.g. checkSize: with
    %   throwInvalidData the error would seem to come from the helper.
    %
    %   See also pcore.internal.throwInvalidData.

    arguments
        message (1,1) string
    end
    arguments (Repeating)
        formatArgs
    end

    exception = MException("pcore:validation:invalidData", message, formatArgs{:});
end
