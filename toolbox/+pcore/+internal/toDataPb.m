function dataPb = toDataPb(data, purpose)
    %TODATAPB  Return the Data message that may be written or shown.
    %
    %   dataPb = toDataPb(data, "write") returns the Data message that the
    %   functions for the binary representation encode. The pcore specification
    %   only lets a library write data that it has compressed itself, and a
    %   struct does not tell where it comes from. DATA is therefore
    %   decompressed and compressed again: the result satisfies the rules for
    %   reading and for compressing and carries the versions of this library,
    %   whatever DATA contained there. Data of an older version is saved as
    %   data of this version, data of a newer version throws
    %   pcore:validation:unsupportedVersion. Unknown fields of a file are not
    %   written.
    %
    %   dataPb = toDataPb(data, "show") returns the Data message for the JSON
    %   representation, which is a view and not written data: DATA checked
    %   against the rules for reading only, with the field names of the proto
    %   file and with its own versions.
    %
    %   DATA must be compressed data. Decompressed data throws
    %   pcore:validation:invalidData as if it came from the calling function.
    %
    %   See also pcore.internal.dataPbOut, pcore.internal.isCompressedForm.

    arguments
        data (1,1) struct
        purpose (1,1) string {mustBeMember(purpose, ["write", "show"])}
    end

    import pcore.compress
    import pcore.decompress
    import pcore.internal.dataPbOut
    import pcore.internal.invalidDataError
    import pcore.internal.isCompressedForm
    import pcore.internal.normalizeDataPb
    import pcore.internal.validateCompressed

    if ~isCompressedForm(data)
        throwAsCaller(invalidDataError( ...
            "The data must be compressed data. Convert decompressed data with pcore.compress first."));
    end
    if purpose == "write"
        dataPb = compress(decompress(data));
    else
        normalized = normalizeDataPb(data);
        validateCompressed(normalized);
        dataPb = dataPbOut(normalized);
    end
end
