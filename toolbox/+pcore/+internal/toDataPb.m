function dataPb = toDataPb(data)
    %TODATAPB  Return the valid Data message of compressed data.
    %
    %   dataPb = toDataPb(data) returns the Data message that the writing
    %   functions encode: DATA checked against the decompression rules of the
    %   pcore specification, with the field names of the proto file. Fields
    %   that pcore.proto does not know are dropped.
    %
    %   DATA must be compressed data. Decompressed data throws
    %   pcore:validation:invalidData as if it came from the calling function,
    %   because the writing functions only take compressed data, as in the
    %   pcore libraries for TypeScript and C++.
    %
    %   See also pcore.internal.dataPbOut, pcore.internal.isCompressedForm.

    arguments
        data (1,1) struct
    end

    import pcore.internal.dataPbOut
    import pcore.internal.isCompressedForm
    import pcore.internal.normalizeDataPb
    import pcore.internal.validateCompressed

    if ~isCompressedForm(data)
        throwAsCaller(MException("pcore:validation:invalidData", ...
            "The data must be compressed data. Convert decompressed data with pcore.compress first."));
    end
    normalized = normalizeDataPb(data);
    validateCompressed(normalized);
    dataPb = dataPbOut(normalized);
end
