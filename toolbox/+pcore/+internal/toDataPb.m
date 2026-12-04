function dataPb = toDataPb(data)
    %TODATAPB  Return valid compressed data for data of either form.
    %
    %   dataPb = toDataPb(data) returns the Data message that the writing
    %   functions encode. Decompressed data is compressed, see pcore.compress.
    %   Compressed data is checked against the decompression rules of the pcore
    %   specification and returned with the field names of the proto file.
    %
    %   Fields of compressed data that pcore.proto does not know are dropped.
    %
    %   See also pcore.internal.toDecompressed, pcore.internal.dataPbOut.

    arguments
        data (1,1) struct
    end

    import pcore.compress
    import pcore.internal.dataPbOut
    import pcore.internal.isCompressedForm
    import pcore.internal.normalizeDataPb
    import pcore.internal.validateCompressed

    if isCompressedForm(data)
        normalized = normalizeDataPb(data);
        validateCompressed(normalized);
        dataPb = dataPbOut(normalized);
    else
        dataPb = compress(data);
    end
end
