function write(data, filename)
    %WRITE  Write pcore data to a binary *.pcore file.
    %
    %   pcore.write(data, filename) writes the binary protobuf encoding of the
    %   Data message, which every pcore library reads. The usual file name
    %   extension is .pcore.
    %
    %   DATA is decompressed data (see pcore.makeData), which is compressed
    %   first, or compressed data (the Data message as a struct, see
    %   pcore.compress), which is checked against the decompression rules of
    %   the pcore specification.
    %
    %   The file is replaced as a whole: the content is written into a new file
    %   next to it, which then takes the place of the old one. If writing
    %   fails, e.g. because the disk is full, an existing file stays as it was.
    %   The folder must therefore be writable.
    %
    %   Structurally inconsistent data throws pcore:validation:invalidData, a
    %   value outside of its allowed range throws pcore:validation:wrongValue.
    %   A file that cannot be written throws pcore:file:cannotWrite.
    %
    %   Example
    %     data = pcore.makeData([1; 2; 3], pcore.ecgSensor(int64([5; 6; 7])));
    %     pcore.write(data, "recording.pcore");
    %
    %   See also pcore.read, pcore.encode, pcore.writeJson.

    arguments
        data (1,1) struct
        filename (1,1) string {mustBeNonzeroLengthText}
    end

    import pcore.encode

    bytes = encode(data);

    [~, temporarySuffix] = fileparts(tempname);
    temporaryFile = filename + ".tmp-" + temporarySuffix;
    [fileId, reason] = fopen(temporaryFile, "w");
    if fileId < 0
        error("pcore:file:cannotWrite", "The file ""%s"" cannot be written: %s", filename, reason);
    end
    nWritten = fwrite(fileId, bytes, "uint8");
    fclose(fileId);
    if nWritten ~= numel(bytes)
        delete(temporaryFile);
        error("pcore:file:cannotWrite", ...
            "The file ""%s"" cannot be written: only %d of %d bytes fit.", filename, nWritten, numel(bytes));
    end

    [isMoved, reason] = movefile(temporaryFile, filename, "f");
    if ~isMoved
        delete(temporaryFile);
        error("pcore:file:cannotWrite", "The file ""%s"" cannot be written: %s", filename, reason);
    end
end
