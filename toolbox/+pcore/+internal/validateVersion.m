function validateVersion(metadataPb, operation)
    %VALIDATEVERSION  Check the version rule of the pcore specification.
    %
    %   validateVersion(metadataPb, "decompress") throws
    %   pcore:validation:unsupportedVersion if this library does not support
    %   the minimum reader version of the normalized metadata: its
    %   min_reader_version or, if that is not set, its pcore_version, as in all
    %   data written before version 2.2.0.
    %
    %   validateVersion(metadataPb, "compress") checks the pcore_version
    %   instead; the min_reader_version is not considered. Data of a newer
    %   version may therefore be readable, but it is never compressed again:
    %   the library may have ignored parts that it does not know.
    %
    %   A version is supported if it has the major number of pcore.specVersion
    %   and not a higher minor number. The patch number is not compared. A
    %   version that is not set or 0.0.0 counts as 2.0.0, because files of
    %   version 2.0.0 exist that do not carry their version. A
    %   min_reader_version that is set to 0.0.0 is set: the pcore_version does
    %   not take its place. Missing metadata has no version.
    %
    %   This is the function IsUnsupportedVersion of the specification.
    %
    %   See also pcore.specVersion, pcore.internal.minReaderVersion.

    arguments
        metadataPb
        operation (1,1) string {mustBeMember(operation, ["compress", "decompress"])}
    end

    import pcore.internal.throwUnsupportedVersion
    import pcore.specVersion

    version = [];
    if ~isempty(metadataPb)
        version = metadataPb.pcore_version;
        if operation == "decompress" && ~isempty(metadataPb.min_reader_version)
            version = metadataPb.min_reader_version;
        end
    end
    if isempty(version) || (version.major == 0 && version.minor == 0 && version.patch == 0)
        version = struct("major", uint32(2), "minor", uint32(0), "patch", uint32(0));
    end

    implemented = specVersion();
    if version.major ~= implemented.major || version.minor > implemented.minor
        throwUnsupportedVersion("The data needs pcore version %d.%d, but this library implements " ...
            + "version %d.%d. Use a library for that version.", ...
            version.major, version.minor, implemented.major, implemented.minor);
    end
end
