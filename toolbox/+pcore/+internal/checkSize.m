function checkSize(nBytes, maxSizeInBytes, subject)
    %CHECKSIZE  Reject input that is larger than the limit of the caller.
    %
    %   checkSize(nBytes, maxSizeInBytes, subject) throws
    %   pcore:validation:invalidData as if it came from the calling function,
    %   if NBYTES exceeds MAXSIZEINBYTES. SUBJECT names the input in the
    %   message, e.g. "The file". Inf means no limit.

    arguments
        nBytes (1,1) double
        maxSizeInBytes (1,1) double
        subject (1,1) string
    end

    import pcore.internal.invalidDataError

    if nBytes > maxSizeInBytes
        throwAsCaller(invalidDataError( ...
            "%s is larger than the maximum of %d bytes given in the options.", subject, maxSizeInBytes));
    end
end
