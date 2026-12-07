function readerVersion = minReaderVersion()
    %MINREADERVERSION  Oldest version whose libraries read data of this library.
    %
    %   version = minReaderVersion() returns a struct with the uint32 fields
    %   major, minor and patch. pcore.compress writes it into the metadata as
    %   min_reader_version.
    %
    %   The value is fixed for every version of the specification, see the
    %   table in its section "Minimum reader version": data of version 2.3 is
    %   read from version 2.1 on. The patch number is always 0. Look at that
    %   table whenever pcore.specVersion changes.
    %
    %   See also pcore.specVersion, pcore.internal.validateVersion.

    readerVersion = struct("major", uint32(2), "minor", uint32(1), "patch", uint32(0));
end
