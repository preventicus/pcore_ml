function dataPb = readJson(filename, opts)
    %READJSON  Read compressed pcore data from a JSON file.
    %
    %   dataPb = pcore.readJson(filename) reads a UTF-8 encoded file with
    %   either JSON form of pcore and returns valid compressed data, see
    %   pcore.fromJson. pcore.decompress converts it into timestamps and values.
    %
    %   dataPb = pcore.readJson(filename, MaxSizeInBytes=n) rejects a file of
    %   more than n bytes with pcore:validation:invalidData before it is read.
    %   The default is no limit.
    %
    %   A file that does not exist or cannot be opened throws
    %   pcore:file:cannotRead, as in pcore.read.
    %
    %   See also pcore.fromJson, pcore.writeJson.

    arguments
        filename (1,1) string {mustBeNonzeroLengthText}
        opts.MaxSizeInBytes (1,1) double {mustBeNonnegative} = Inf
    end

    import pcore.fromJson
    import pcore.internal.readBytes

    bytes = readBytes(filename, opts.MaxSizeInBytes);
    % A byte order mark at the start of the file is no part of the JSON text.
    if numel(bytes) >= 3 && isequal(bytes(1:3), uint8([239 187 191]))
        bytes = bytes(4:end);
    end
    dataPb = fromJson(string(native2unicode(bytes, "UTF-8")));
end
