function replaceFile(filename, bytes)
    %REPLACEFILE  Replace a file as a whole with new content, or create it.
    %
    %   replaceFile(filename, bytes) writes BYTES into a new file next to
    %   FILENAME, which then takes the place of the old one by renaming. The
    %   file is therefore always either the complete old or the complete new
    %   one: if writing fails, e.g. because the disk is full, an existing file
    %   stays as it was. At most a temporary file "<filename>.tmp-..." remains
    %   if MATLAB is terminated while writing.
    %
    %   As in the pcore libraries for TypeScript and C++:
    %     - An existing file keeps its permissions. The temporary file starts
    %       as a copy of it for that, because no function of MATLAB sets the
    %       permissions to read a file.
    %     - If FILENAME is a symbolic link, the file it points to is replaced.
    %       This needs isSymbolicLink, so R2024b or newer; older releases
    %       replace the link by a regular file.
    %   Unlike in those libraries:
    %     - A new file gets the permissions that the system gives new files
    %       (the umask), not 0600.
    %     - The content is not forced to the disk before renaming (no fsync),
    %       so after a power failure the new file can be incomplete.
    %   Base MATLAB offers no function for either.
    %
    %   A file that cannot be written throws pcore:file:cannotWrite.
    %
    %   See also pcore.write, pcore.writeJson.

    arguments
        filename (1,1) string {mustBeNonzeroLengthText}
        bytes uint8 {mustBeVector(bytes, "allow-all-empties")}
    end

    target = followLink(filename);
    % movefile would move the temporary file into a folder of that name
    % instead of failing, and leave a file with data that nobody knows of.
    if isfolder(target)
        error("pcore:file:cannotWrite", "The file ""%s"" cannot be written: it is a folder.", filename);
    end
    [~, temporarySuffix] = fileparts(tempname);
    temporaryFile = target + ".tmp-" + temporarySuffix;

    isCopy = isfile(target) && copyfile(target, temporaryFile);
    isMadeWritable = false;
    [fileId, reason] = fopen(temporaryFile, "w");
    if fileId < 0 && isCopy
        % The copy of a read-only file is read-only as well.
        isMadeWritable = setOwnerWritable(temporaryFile, true);
        [fileId, reason] = fopen(temporaryFile, "w");
    end
    if fileId < 0
        discard(temporaryFile);
        error("pcore:file:cannotWrite", "The file ""%s"" cannot be written: %s", filename, reason);
    end
    nWritten = fwrite(fileId, bytes, "uint8");
    fclose(fileId);
    if nWritten ~= numel(bytes)
        discard(temporaryFile);
        error("pcore:file:cannotWrite", ...
            "The file ""%s"" cannot be written: only %d of %d bytes fit.", filename, nWritten, numel(bytes));
    end
    if isMadeWritable
        setOwnerWritable(temporaryFile, false);
    end

    [isMoved, reason] = movefile(temporaryFile, target, "f");
    if ~isMoved
        discard(temporaryFile);
        error("pcore:file:cannotWrite", "The file ""%s"" cannot be written: %s", filename, reason);
    end
end

function target = followLink(filename)
    %FOLLOWLINK  File that a symbolic link points to, otherwise the name itself.
    %   A link whose target does not exist is replaced itself, as in pcore_ts.

    arguments
        filename (1,1) string
    end

    target = filename;
    if isMATLABReleaseOlderThan("R2024b")
        return
    end
    [isLink, linkTarget] = isSymbolicLink(filename);
    if isLink && ~ismissing(linkTarget) && isfile(linkTarget)
        target = linkTarget;
    end
end

function isChanged = setOwnerWritable(file, isWritable)
    %SETOWNERWRITABLE  Give or take the permission of the owner to write a file.

    arguments
        file (1,1) string
        isWritable (1,1) logical
    end

    attribute = "-w";
    if isWritable
        attribute = "+w";
    end
    if isunix
        isChanged = fileattrib(file, attribute, "u"); %#ok<FILEATTRIB> filePermissions needs R2025a
    else
        % Windows knows the read-only attribute of a file, but no users here.
        isChanged = fileattrib(file, attribute); %#ok<FILEATTRIB> filePermissions needs R2025a
    end
end

function discard(file)
    %DISCARD  Delete the temporary file if it exists.

    arguments
        file (1,1) string
    end

    if isfile(file)
        setOwnerWritable(file, true);
        delete(file);
    end
end
