function throwUndecodable(cause, subject)
    %THROWUNDECODABLE  Report an error of the generated protobuf code as invalid data.
    %
    %   throwUndecodable(cause, subject) throws pcore:validation:invalidData as
    %   if it came from the calling function, if CAUSE was thrown by the code
    %   that matlab-protobuf generated (its identifiers start with
    %   "protobuf:"): the content is then truncated, damaged or not pcore data.
    %   SUBJECT names the content in the message, e.g. "The bytes". Every other
    %   error is rethrown unchanged.

    arguments
        cause (1,1) MException
        subject (1,1) string
    end

    if ~startsWith(cause.identifier, "protobuf:")
        rethrow(cause);
    end
    throwAsCaller(MException("pcore:validation:invalidData", ...
        "%s cannot be decoded as pcore data: %s", subject, cause.message));
end
