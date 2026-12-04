function bytes = encode(data)
    %ENCODE  Convert pcore data into the content of a *.pcore file.
    %
    %   bytes = pcore.encode(data) returns the binary protobuf encoding of the
    %   Data message as uint8 row. Use it to pass the content of a *.pcore file
    %   on without a file, e.g. over the network; pcore.write writes a file.
    %
    %   DATA is decompressed data (see pcore.makeData), which is compressed
    %   first, or compressed data (the Data message as a struct, see
    %   pcore.compress), which is checked against the decompression rules of
    %   the pcore specification. Fields of compressed data that pcore.proto
    %   does not know are not written.
    %
    %   Structurally inconsistent data throws pcore:validation:invalidData, a
    %   value outside of its allowed range throws pcore:validation:wrongValue.
    %
    %   Example
    %     data = pcore.makeData([1; 2; 3], pcore.ecgSensor(int64([5; 6; 7])));
    %     bytes = pcore.encode(data);
    %     isequal(pcore.decode(bytes), pcore.decompress(pcore.compress(data)))
    %
    %   See also pcore.decode, pcore.write, pcore.compress.

    arguments
        data (1,1) struct
    end

    import pcore.internal.toDataPb

    bytes = pcore.pb.Data.encode(toDataPb(data));
end
