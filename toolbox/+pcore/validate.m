function validate(data)
    %VALIDATE  Check data against the rules of the pcore specification.
    %
    %   pcore.validate(data) checks decompressed data (see pcore.makeData)
    %   against the compression rules and compressed data (the Data message as
    %   a struct, see pcore.compress) against the decompression rules. It
    %   returns nothing if the data is valid.
    %
    %   Data that needs another version of the library throws
    %   pcore:validation:unsupportedVersion, structurally inconsistent data
    %   throws pcore:validation:invalidData, a value outside of its allowed
    %   range throws pcore:validation:wrongValue.
    %
    %   See also pcore.compress, pcore.decompress.

    arguments
        data (1,1) struct
    end

    import pcore.internal.isCompressedForm
    import pcore.internal.normalizeData
    import pcore.internal.normalizeDataPb
    import pcore.internal.validateCompressed
    import pcore.internal.validateDecompressed

    if isCompressedForm(data)
        validateCompressed(normalizeDataPb(data));
    else
        validateDecompressed(normalizeData(data));
    end
end
