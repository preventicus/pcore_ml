function write(dataPb, filename)
    %WRITE  Write pcore data to a binary *.pcore file.
    %
    %   pcore.write(dataPb, filename) writes the binary protobuf encoding of the
    %   Data message, which every pcore library reads. The usual file name
    %   extension is .pcore.
    %
    %   DATAPB is compressed data (the Data message as a struct, see
    %   pcore.compress). Decompressed data (see pcore.makeData) must be
    %   compressed with pcore.compress first.
    %
    %   The file is replaced as a whole: the content is written into a new file
    %   next to it, which then takes the place of the old one. If writing
    %   fails, e.g. because the disk is full, an existing file stays as it was.
    %   The folder must therefore be writable. As in the pcore libraries for
    %   TypeScript and C++, an existing file keeps its permissions, and if
    %   FILENAME is a symbolic link, the file it points to is replaced (R2024b
    %   or newer; older releases replace the link by a regular file).
    %
    %   Two things that those libraries do are not possible in base MATLAB:
    %     - A new file gets the permissions that the system gives new files,
    %       so others may be able to read it. Restrict the folder or the file
    %       yourself if the data needs it (on Linux and macOS: chmod 600).
    %     - The content is not forced to the disk (no fsync). After a power
    %       failure right after writing, the file can be incomplete.
    %
    %   The specification only lets a library write data that it has
    %   compressed itself. DATAPB is therefore decompressed and compressed
    %   again before it is written, so it must satisfy the rules for reading
    %   and for compressing, and the result carries the versions of this
    %   library (pcore.specVersion), whatever DATAPB contained there:
    %     - Data that was read from an older file is saved as data of this
    %       version. A file written before the channel fields existed needs
    %       unique sensors first.
    %     - Data of a newer version throws pcore:validation:unsupportedVersion,
    %       even if it could be read: only a library of that version saves it.
    %     - Fields of a newer pcore.proto (unknownFields) are not written.
    %
    %   Decompressed or structurally inconsistent data throws
    %   pcore:validation:invalidData, a value outside of its allowed range
    %   throws pcore:validation:wrongValue.
    %   A file that cannot be written throws pcore:file:cannotWrite.
    %
    %   Example
    %     data = pcore.makeData([1; 2; 3], pcore.ecgSensor(int64([5; 6; 7])));
    %     pcore.write(pcore.compress(data), "recording.pcore");
    %
    %   See also pcore.read, pcore.encode, pcore.writeJson.

    arguments
        dataPb (1,1) struct
        filename (1,1) string {mustBeNonzeroLengthText}
    end

    import pcore.encode
    import pcore.internal.replaceFile

    replaceFile(filename, encode(dataPb));
end
