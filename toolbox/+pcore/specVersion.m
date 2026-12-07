function implemented = specVersion()
    %SPECVERSION  Version of the pcore specification that this library implements.
    %
    %   version = pcore.specVersion() returns a struct with the uint32 fields
    %   major, minor and patch. pcore.compress writes it into the metadata as
    %   pcore_version. Data is read if it needs the same major version and not
    %   a higher minor version, see pcore.decompress.
    %
    %   The version must match the tag in the file .pcore-version of the
    %   repository.

    implemented = struct("major", uint32(2), "minor", uint32(3), "patch", uint32(0));
end
