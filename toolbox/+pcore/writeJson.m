function writeJson(data, filename, opts)
    %WRITEJSON  Write pcore data to a JSON file.
    %
    %   pcore.writeJson(data, filename) writes the decompressed JSON form of
    %   DATA as UTF-8 encoded file, see pcore.toJson. The usual file name
    %   extension is .pcore.json.
    %
    %   pcore.writeJson(___, Form="compressed") writes the JSON representation
    %   of compressed data instead, the protobuf JSON format of the Data
    %   message.
    %
    %   pcore.writeJson(___, PrettyPrint=true) adds line breaks and indentation.
    %
    %   See also pcore.toJson, pcore.readJson.

    arguments
        data (1,1) struct
        filename (1,1) string
        opts.Form (1,1) string {mustBeMember(opts.Form, ["decompressed", "compressed"])} = "decompressed"
        opts.PrettyPrint (1,1) logical = false
    end

    import pcore.toJson

    text = toJson(data, Form=opts.Form, PrettyPrint=opts.PrettyPrint);
    writelines(text, filename, Encoding="UTF-8");
end
