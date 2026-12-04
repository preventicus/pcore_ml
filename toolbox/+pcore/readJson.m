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
    %   See also pcore.fromJson, pcore.writeJson.

    arguments
        filename (1,1) string {mustBeFile}
        opts.MaxSizeInBytes (1,1) double {mustBeNonnegative} = Inf
    end

    import pcore.fromJson
    import pcore.internal.checkSize

    checkSize(dir(filename).bytes, opts.MaxSizeInBytes, "The file");
    dataPb = fromJson(join(readlines(filename, Encoding="UTF-8"), newline));
end
