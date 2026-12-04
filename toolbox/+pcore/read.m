function data = read(filename, opts)
    %READ  Read pcore data from a binary *.pcore file.
    %
    %   data = pcore.read(filename) reads the file, validates its content
    %   according to the decompression rules of the pcore specification and
    %   returns decompressed data, see pcore.decompress.
    %
    %   dataPb = pcore.read(filename, Form="compressed") returns the validated
    %   compressed data instead: the Data message as a struct, see
    %   pcore.compress. pcore.inspect summarizes it without decompressing.
    %
    %   A file that is truncated, damaged or not a pcore file, and structurally
    %   inconsistent data throw pcore:validation:invalidData. A value outside of
    %   its allowed range throws pcore:validation:wrongValue. A file that cannot
    %   be opened throws pcore:file:cannotRead.
    %
    %   Example
    %     data = pcore.read("recording.pcore");
    %     sensorTable = pcore.toTimetable(data);
    %
    %   See also pcore.write, pcore.decode, pcore.readJson.

    arguments
        filename (1,1) string {mustBeFile}
        opts.Form (1,1) string {mustBeMember(opts.Form, ["decompressed", "compressed"])} = "decompressed"
    end

    import pcore.decode

    [fileId, reason] = fopen(filename, "r");
    if fileId < 0
        error("pcore:file:cannotRead", "The file ""%s"" cannot be opened: %s", filename, reason);
    end
    closeFile = onCleanup(@() fclose(fileId));
    bytes = fread(fileId, [1 Inf], "*uint8");

    data = decode(bytes, Form=opts.Form);
end
