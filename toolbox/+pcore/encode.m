function bytes = encode(dataPb)
    %ENCODE  Convert pcore data into the content of a *.pcore file.
    %
    %   bytes = pcore.encode(dataPb) returns the binary protobuf encoding of the
    %   Data message as uint8 row. Use it to pass the content of a *.pcore file
    %   on without a file, e.g. over the network; pcore.write writes a file.
    %
    %   DATAPB is compressed data (the Data message as a struct, see
    %   pcore.compress). Decompressed data (see pcore.makeData) must be
    %   compressed with pcore.compress first.
    %
    %   The specification only lets a library write data that it has
    %   compressed itself. DATAPB is therefore decompressed and compressed
    %   again before it is written, so it must satisfy the rules for reading
    %   and for compressing, and the result carries the versions of this
    %   library (pcore.specVersion), whatever DATAPB contained there:
    %     - Data that was read from an older file is saved as data of this
    %       version. A file written before the channel fields existed needs
    %       unique sensors first.
    %     - Data of a newer version throws pcore:validation:unsupportedVersion,
    %       even if it could be read: only a library of that version saves it.
    %     - Fields of a newer pcore.proto (unknownFields) are not written.
    %
    %   Decompressed or structurally inconsistent data throws
    %   pcore:validation:invalidData, a value outside of its allowed range
    %   throws pcore:validation:wrongValue.
    %
    %   Example
    %     data = pcore.makeData([1; 2; 3], pcore.ecgSensor(int64([5; 6; 7])));
    %     dataPb = pcore.compress(data);
    %     bytes = pcore.encode(dataPb);
    %     isequal(pcore.decode(bytes), dataPb)
    %
    %   See also pcore.decode, pcore.write, pcore.compress.

    arguments
        dataPb (1,1) struct
    end

    import pcore.internal.toDataPb

    bytes = pcore.pb.Data.encode(toDataPb(dataPb, "write"));
end
