function data = readJson(filename, opts)
    %READJSON  Read pcore data from a JSON file.
    %
    %   data = pcore.readJson(filename) reads a UTF-8 encoded file with either
    %   JSON form of pcore and returns decompressed data, see pcore.fromJson.
    %
    %   dataPb = pcore.readJson(filename, Form="compressed") returns valid
    %   compressed data instead, see pcore.compress.
    %
    %   See also pcore.fromJson, pcore.writeJson.

    arguments
        filename (1,1) string {mustBeFile}
        opts.Form (1,1) string {mustBeMember(opts.Form, ["decompressed", "compressed"])} = "decompressed"
    end

    import pcore.fromJson

    data = fromJson(join(readlines(filename, Encoding="UTF-8"), newline), Form=opts.Form);
end
