function writeJson(data, filename, opts)
    %WRITEJSON  Write pcore data to a JSON file.
    %
    %   pcore.writeJson(dataPb, filename) writes the decompressed JSON form of
    %   the compressed data DATAPB as UTF-8 encoded file, see pcore.toJson. The
    %   usual file name extension is .pcore.json.
    %
    %   pcore.writeJson(___, Form="compressed") writes the JSON representation
    %   of compressed data instead, the protobuf JSON format of the Data
    %   message.
    %
    %   For the decompressed form, decompressed data is accepted as well, see
    %   pcore.toJson.
    %
    %   pcore.writeJson(___, PrettyPrint=true) adds line breaks and indentation.
    %
    %   The file is replaced as a whole like a binary file, with the same
    %   limits: a new file gets the permissions that the system gives new
    %   files, and the content is not forced to the disk, see pcore.write.
    %   A file that cannot be written throws pcore:file:cannotWrite.
    %
    %   See also pcore.toJson, pcore.readJson.

    arguments
        data (1,1) struct
        filename (1,1) string {mustBeNonzeroLengthText}
        opts.Form (1,1) string {mustBeMember(opts.Form, ["decompressed", "compressed"])} = "decompressed"
        opts.PrettyPrint (1,1) logical = false
    end

    import pcore.internal.replaceFile
    import pcore.toJson

    text = toJson(data, Form=opts.Form, PrettyPrint=opts.PrettyPrint);
    replaceFile(filename, unicode2native(text + newline, "UTF-8"));
end
