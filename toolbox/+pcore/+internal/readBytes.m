function bytes = readBytes(filename, maxSizeInBytes)
    %READBYTES  Read a whole file as bytes.
    %
    %   bytes = readBytes(filename, maxSizeInBytes) returns the content of the
    %   file as uint8 row. A file of more than MAXSIZEINBYTES bytes throws
    %   pcore:validation:invalidData before it is read; Inf means no limit.
    %
    %   A file that does not exist or cannot be opened throws
    %   pcore:file:cannotRead, for the binary and the JSON files alike.
    %
    %   See also pcore.read, pcore.readJson, pcore.internal.replaceFile.

    arguments
        filename (1,1) string {mustBeNonzeroLengthText}
        maxSizeInBytes (1,1) double {mustBeNonnegative}
    end

    import pcore.internal.checkSize

    if ~isfile(filename)
        error("pcore:file:cannotRead", "The file ""%s"" does not exist.", filename);
    end
    [fileId, reason] = fopen(filename, "r");
    if fileId < 0
        error("pcore:file:cannotRead", "The file ""%s"" cannot be opened: %s", filename, reason);
    end
    closeFile = onCleanup(@() fclose(fileId));
    fseek(fileId, 0, "eof");
    checkSize(ftell(fileId), maxSizeInBytes, "The file");
    frewind(fileId);
    bytes = fread(fileId, [1 Inf], "*uint8");
end
