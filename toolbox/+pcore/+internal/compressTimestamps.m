function [firstMs, outerMs, innerMs, sectionsSizes] = compressTimestamps(timestamps)
    %COMPRESSTIMESTAMPS  Compress Unix timestamps into sections of constant step.
    %
    %   [firstMs, outerMs, innerMs, sectionsSizes] = compressTimestamps(timestamps)
    %   implements CompressTimestamps of the pcore specification for strictly
    %   increasing Unix timestamps in milliseconds. All outputs are int64:
    %     firstMs        first timestamp, 0 if there is none
    %     outerMs        per section: time since the start of the previous
    %                    section, 0 for the first section
    %     innerMs        per section: step between its timestamps, 0 for a
    %                    section with a single timestamp
    %     sectionsSizes  per section: number of timestamps
    %
    %   The durations are not limited to uint32 here; validateDecompressed
    %   checks that.
    %
    %   See also pcore.internal.decompressTimestamps, pcore.internal.findSectionStarts.

    arguments
        timestamps (:,1) int64
    end

    import pcore.internal.findSectionStarts

    firstMs = int64(0);
    outerMs = zeros(0, 1, "int64");
    innerMs = zeros(0, 1, "int64");
    sectionsSizes = zeros(0, 1, "int64");
    nTimestamps = numel(timestamps);
    if nTimestamps == 0
        return
    end

    firstMs = timestamps(1);
    idxStarts = findSectionStarts(timestamps);
    sectionsSizes = int64(diff([idxStarts; nTimestamps + 1]));
    outerMs = [int64(0); diff(timestamps(idxStarts))];
    innerMs = zeros(numel(idxStarts), 1, "int64");
    hasStep = sectionsSizes > 1;
    innerMs(hasStep) = timestamps(idxStarts(hasStep) + 1) - timestamps(idxStarts(hasStep));
end
