function data = decode(bytes, opts)
    %DECODE  Read pcore data from the content of a *.pcore file.
    %
    %   data = pcore.decode(bytes) decodes the binary protobuf encoding of the
    %   Data message, validates it according to the decompression rules of the
    %   pcore specification and returns decompressed data, see
    %   pcore.decompress. Use it for content that does not come from a file,
    %   e.g. received over the network; pcore.read reads a file.
    %
    %   dataPb = pcore.decode(bytes, Form="compressed") returns the validated
    %   compressed data instead: the Data message as a struct, see
    %   pcore.compress. pcore.inspect summarizes it without decompressing.
    %
    %   Bytes that are truncated, damaged or not pcore data, and structurally
    %   inconsistent data throw pcore:validation:invalidData. A value outside of
    %   its allowed range throws pcore:validation:wrongValue.
    %
    %   To examine content that the validation rejects, decode it without any
    %   check with pcore.pb.Data.decode(bytes).
    %
    %   See also pcore.encode, pcore.read, pcore.decompress.

    arguments
        bytes (1,:) uint8
        opts.Form (1,1) string {mustBeMember(opts.Form, ["decompressed", "compressed"])} = "decompressed"
    end

    import pcore.decompress
    import pcore.internal.normalizeDataPb
    import pcore.internal.throwUndecodable
    import pcore.internal.validateCompressed

    try
        dataPb = pcore.pb.Data.decode(bytes);
    catch cause
        throwUndecodable(cause, "The bytes");
    end

    if opts.Form == "compressed"
        validateCompressed(normalizeDataPb(dataPb));
        data = dataPb;
    else
        data = decompress(dataPb);
    end
end
