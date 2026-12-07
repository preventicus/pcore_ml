function dataPb = fromJson(text, opts)
    %FROMJSON  Read compressed pcore data from JSON text.
    %
    %   dataPb = pcore.fromJson(text) reads either JSON form of pcore and
    %   returns valid compressed data: the Data message as a struct, see
    %   pcore.compress. pcore.decompress converts it into timestamps and values.
    %
    %   - The JSON representation of compressed data that the pcore
    %     specification defines: the protobuf JSON format of the Data message,
    %     with everything that this format allows, e.g. numbers instead of
    %     strings for 64-bit integers and the field names of the proto file.
    %     It is validated like the content of a *.pcore file.
    %   - The decompressed form written by pcore.toJson and by the pcore
    %     libraries for TypeScript and C++. It is compressed, which validates
    %     it, see pcore.compress. A missing channel counts as 0. It is read
    %     as strictly as those libraries read it:
    %       * timestamps and values are lists of numbers, also for a single
    %         number; wavelengthNm and channel are numbers; the metadata has
    %         the protobuf JSON format of the Metadata message.
    %       * An enum is its name without prefix in capital letters
    %         ("GREEN", "X_COORDINATE") or, for a value that has no name in
    %         this version, its number (99). Any other text, e.g. "green",
    %         "COLOR_GREEN" or "99", is an unknown name. It counts as
    %         unspecified and is rejected with pcore:validation:wrongValue.
    %
    %   dataPb = pcore.fromJson(text, MaxSizeInBytes=n) rejects text of more
    %   than n bytes in UTF-8 with pcore:validation:invalidData before it is
    %   parsed. Set it for text from a source you do not control. The default
    %   is no limit.
    %
    %   Keys that pcore does not know are ignored in both forms, so that JSON
    %   of a newer version of the specification can be read.
    %
    %   Data that needs another version of the library throws
    %   pcore:validation:unsupportedVersion, see pcore.decompress.
    %
    %   64-bit integers are read without rounding. Text that is not JSON or has
    %   neither form, a value of the wrong JSON type (e.g. text or null where
    %   a number belongs) and structurally inconsistent data throw
    %   pcore:validation:invalidData; a number with a fraction where an
    %   integer belongs or outside of its allowed range throws
    %   pcore:validation:wrongValue. The messages name the field, never the
    %   value, because they end up in logs.
    %
    %   See also pcore.toJson, pcore.readJson, pcore.decompress.

    arguments
        text (1,1) string
        opts.MaxSizeInBytes (1,1) double {mustBeNonnegative} = Inf
    end

    import pcore.compress
    import pcore.internal.checkSize
    import pcore.internal.json.readDecompressed
    import pcore.internal.normalizeDataPb
    import pcore.internal.throwInvalidData
    import pcore.internal.throwUndecodable
    import pcore.internal.validateCompressed

    if isfinite(opts.MaxSizeInBytes)
        checkSize(numel(unicode2native(text, "UTF-8")), opts.MaxSizeInBytes, "The JSON text");
    end
    % The parser of the generated code keeps what jsondecode loses: all digits
    % of 64-bit integers and the difference between [5] and 5, [] and null.
    try
        root = pcore.pb.runtime.jsonParse(text);
    catch cause
        if ~startsWith(cause.identifier, "protobuf:")
            rethrow(cause);
        end
        throwInvalidData("The text is not valid JSON.");
    end
    if ~(isstruct(root) && isfield(root, "keys"))
        throwInvalidData("The JSON text must hold one object.");
    end

    % As in the other libraries, the timestamps container marks the compressed form.
    if any(ismember(root.keys, ["compressedTimestampsContainer", "compressed_timestamps_container"]))
        try
            dataPb = pcore.pb.runtime.jsonMessageValue("pcore.pb.Data", root, true);
        catch cause
            throwUndecodable(cause, "The JSON text", false);
        end
        validateCompressed(normalizeDataPb(dataPb));
        return
    end
    dataPb = compress(readDecompressed(root));
end
