function version = specVersion()
    %SPECVERSION  Version of the pcore specification that this library implements.
    %
    %   version = pcore.specVersion() returns a struct with the uint32 fields
    %   major, minor and patch. pcore.compress writes it into the metadata as
    %   pcore_version.
    %
    %   The version must match the tag in the file .pcore-version of the
    %   repository.

    version = struct("major", uint32(2), "minor", uint32(1), "patch", uint32(0));
end
