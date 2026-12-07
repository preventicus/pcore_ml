function idxStarts = findSectionStarts(timestamps)
    %FINDSECTIONSTARTS  Indices of the timestamps at which a new section starts.
    %
    %   idxStarts = findSectionStarts(timestamps) implements FindSectionIndices
    %   of the pcore specification. It returns the one-based indices into
    %   TIMESTAMPS as a double column; the first one is always 1.
    %
    %   TIMESTAMPS must be strictly increasing. A section is a run of timestamps
    %   with a constant difference. The timestamp that ends a run opens the next
    %   section, and the difference to its successor becomes the reference of
    %   that section.
    %
    %   The loop runs over the runs of equal differences instead of over all
    %   timestamps, so regularly sampled data needs only a few iterations.

    arguments
        timestamps (:,1) int64
    end

    nTimestamps = numel(timestamps);
    if nTimestamps == 0
        idxStarts = zeros(0, 1);
        return
    end
    durationsMs = diff(timestamps);
    if isempty(durationsMs)
        idxStarts = 1;
        return
    end

    % durationsMs(k) lies between the timestamps k and k+1.
    idxRunStarts = find([true; durationsMs(2:end) ~= durationsMs(1:end-1)]);
    nRuns = numel(idxRunStarts);
    isRunOfOne = diff([idxRunStarts; numel(durationsMs) + 1]) == 1;

    idxStarts = zeros(nRuns, 1);
    idxStarts(1) = 1;
    nSections = 1;
    idxRun = 2;
    while idxRun <= nRuns
        % The first duration of this run differs from the reference, so the
        % timestamp behind it starts a new section.
        nSections = nSections + 1;
        idxStarts(nSections) = idxRunStarts(idxRun) + 1;
        if isRunOfOne(idxRun)
            % The run only held the gap between two sections; the next run
            % provides the reference of the new section.
            idxRun = idxRun + 2;
        else
            idxRun = idxRun + 1;
        end
    end
    idxStarts = idxStarts(1:nSections);
end
