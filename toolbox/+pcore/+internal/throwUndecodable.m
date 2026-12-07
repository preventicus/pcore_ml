function throwUndecodable(cause, subject, isShowingCause)
    %THROWUNDECODABLE  Report an error of the generated protobuf code as invalid data.
    %
    %   throwUndecodable(cause, subject, isShowingCause) throws
    %   pcore:validation:invalidData as if it came from the calling function,
    %   if CAUSE was thrown by the code that matlab-protobuf generated (its
    %   identifiers start with "protobuf:"): the content is then truncated,
    %   damaged or not pcore data. SUBJECT names the content in the message,
    %   e.g. "The data". Every other error is rethrown unchanged.
    %
    %   ISSHOWINGCAUSE appends the message of CAUSE. Set it only for bytes,
    %   where that message holds field numbers and positions. For JSON text it
    %   may quote a value of the input, which must not get into a message.

    arguments
        cause (1,1) MException
        subject (1,1) string
        isShowingCause (1,1) logical
    end

    import pcore.internal.invalidDataError

    if ~startsWith(cause.identifier, "protobuf:")
        rethrow(cause);
    end
    text = subject + " cannot be decoded as pcore data";
    if isShowingCause
        text = text + ": " + cause.message;
    else
        text = text + ".";
    end
    throwAsCaller(invalidDataError("%s", text));
end
