function dataPb = read(filename, opts)
    %READ  Read compressed pcore data from a binary *.pcore file.
    %
    %   dataPb = pcore.read(filename) reads the file, validates its content
    %   according to the decompression rules of the pcore specification and
    %   returns the compressed data: the Data message as a struct, see
    %   pcore.compress. pcore.decompress converts it into timestamps and
    %   values, pcore.inspect summarizes it without decompressing.
    %
    %   dataPb = pcore.read(filename, Validate=false) returns the decoded data
    %   without validating it. This is meant for examining a file that the
    %   validation rejects; decompressing such data still fails.
    %
    %   ___ = pcore.read(___, MaxSizeInBytes=n) rejects a file of more than n
    %   bytes with pcore:validation:invalidData before it is read. Set it for
    %   data from a source you do not control, because decoding needs several
    %   times the size of the data in memory. The default is no limit.
    %
    %   Data that needs another version of the library throws
    %   pcore:validation:unsupportedVersion, see pcore.decompress.
    %
    %   A file that is truncated, damaged or not a pcore file, and structurally
    %   inconsistent data throw pcore:validation:invalidData. A value outside of
    %   its allowed range throws pcore:validation:wrongValue. A file that cannot
    %   be opened throws pcore:file:cannotRead.
    %
    %   Example
    %     data = pcore.decompress(pcore.read("recording.pcore"));
    %     sensorTable = pcore.toTimetable(data);
    %
    %   See also pcore.write, pcore.decode, pcore.decompress, pcore.readJson.

    arguments
        filename (1,1) string {mustBeFile}
        opts.Validate (1,1) logical = true
        opts.MaxSizeInBytes (1,1) double {mustBeNonnegative} = Inf
    end

    import pcore.decode
    import pcore.internal.checkSize

    [fileId, reason] = fopen(filename, "r");
    if fileId < 0
        error("pcore:file:cannotRead", "The file ""%s"" cannot be opened: %s", filename, reason);
    end
    closeFile = onCleanup(@() fclose(fileId));
    fseek(fileId, 0, "eof");
    checkSize(ftell(fileId), opts.MaxSizeInBytes, "The file");
    frewind(fileId);
    bytes = fread(fileId, [1 Inf], "*uint8");

    dataPb = decode(bytes, Validate=opts.Validate);
end
