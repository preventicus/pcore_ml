function data = readJson(filename)
    %READJSON  Read decompressed pcore data from a JSON file.
    %
    %   data = pcore.readJson(filename) reads a UTF-8 encoded file with the
    %   decompressed JSON form, see pcore.fromJson.
    %
    %   See also pcore.fromJson, pcore.writeJson.

    arguments
        filename (1,1) string {mustBeFile}
    end

    import pcore.fromJson

    data = fromJson(join(readlines(filename, Encoding="UTF-8"), newline));
end
