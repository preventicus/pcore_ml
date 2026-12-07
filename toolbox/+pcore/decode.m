function dataPb = decode(bytes, opts)
    %DECODE  Read compressed pcore data from the content of a *.pcore file.
    %
    %   dataPb = pcore.decode(bytes) decodes the binary protobuf encoding of the
    %   Data message, validates it according to the decompression rules of the
    %   pcore specification and returns the compressed data: the Data message
    %   as a struct, see pcore.compress. pcore.decompress converts it into
    %   timestamps and values. Use pcore.decode for content that does not come
    %   from a file, e.g. received over the network; pcore.read reads a file.
    %
    %   dataPb = pcore.decode(bytes, Validate=false) returns the decoded data
    %   without validating it. This is meant for examining content that the
    %   validation rejects; decompressing such data still fails.
    %
    %   ___ = pcore.decode(___, MaxSizeInBytes=n) rejects content of more than n
    %   bytes with pcore:validation:invalidData before it is decoded. Set it for
    %   data from a source you do not control, because decoding needs several
    %   times the size of the data in memory. The default is no limit.
    %
    %   Data that needs another version of the library throws
    %   pcore:validation:unsupportedVersion, see pcore.decompress.
    %
    %   Bytes that are truncated, damaged or not pcore data, and structurally
    %   inconsistent data throw pcore:validation:invalidData. A value outside of
    %   its allowed range throws pcore:validation:wrongValue.
    %
    %   See also pcore.encode, pcore.read, pcore.decompress.

    arguments
        bytes (1,:) uint8
        opts.Validate (1,1) logical = true
        opts.MaxSizeInBytes (1,1) double {mustBeNonnegative} = Inf
    end

    import pcore.internal.checkSize
    import pcore.internal.normalizeDataPb
    import pcore.internal.throwUndecodable
    import pcore.internal.validateCompressed

    checkSize(numel(bytes), opts.MaxSizeInBytes, "The data");
    try
        dataPb = pcore.pb.Data.decode(bytes);
    catch cause
        throwUndecodable(cause, "The data", true);
    end
    if opts.Validate
        validateCompressed(normalizeDataPb(dataPb));
    end
end
