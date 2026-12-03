function timestamps = decompressTimestamps(firstMs, outerMs, innerMs, sectionsSizes)
    %DECOMPRESSTIMESTAMPS  Reconstruct Unix timestamps from their sections.
    %
    %   timestamps = decompressTimestamps(firstMs, outerMs, innerMs, sectionsSizes)
    %   implements DecompressTimestamps of the pcore specification and returns
    %   the Unix timestamps in milliseconds as int64 column.
    %
    %   The inputs must be valid according to validateCompressed. int64
    %   arithmetic saturates in MATLAB instead of overflowing; validateCompressed
    %   rejects data whose last timestamp would saturate.
    %
    %   See also pcore.internal.compressTimestamps.

    arguments
        firstMs (1,1) int64
        outerMs (:,1) int64
        innerMs (:,1) int64
        sectionsSizes (:,1) int64
    end

    nSections = numel(sectionsSizes);
    if nSections == 0
        timestamps = zeros(0, 1, "int64");
        return
    end

    sectionStartsMs = firstMs + cumsum(outerMs);
    nPerSection = double(sectionsSizes);
    nTimestamps = sum(nPerSection);
    % The third argument keeps the result a column for a single section.
    idxSection = repelem((1:nSections)', nPerSection, 1);
    idxFirstOfSection = cumsum([1; nPerSection(1:end-1)]);
    % Zero-based position of every timestamp within its section.
    positions = int64((1:nTimestamps)' - idxFirstOfSection(idxSection));
    timestamps = sectionStartsMs(idxSection) + positions .* innerMs(idxSection);
end
