function writeJson(data, filename, opts)
    %WRITEJSON  Write decompressed pcore data to a JSON file.
    %
    %   pcore.writeJson(data, filename) writes the decompressed JSON form of
    %   DATA as UTF-8 encoded file, see pcore.toJson. The usual file name
    %   extension is .pcore.json.
    %
    %   pcore.writeJson(___, PrettyPrint=true) adds line breaks and indentation.
    %
    %   See also pcore.toJson, pcore.readJson.

    arguments
        data (1,1) struct
        filename (1,1) string
        opts.PrettyPrint (1,1) logical = false
    end

    import pcore.toJson

    text = toJson(data, PrettyPrint=opts.PrettyPrint);
    writelines(text, filename, Encoding="UTF-8");
end
