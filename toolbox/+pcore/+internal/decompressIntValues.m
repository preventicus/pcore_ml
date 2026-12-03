function [values, hasOverflow] = decompressIntValues(compressed)
    %DECOMPRESSINTVALUES  Reconstruct integer values from their differences.
    %
    %   [values, hasOverflow] = decompressIntValues(compressed) implements
    %   DecompressIntegerValues of the pcore specification, a cumulative sum.
    %
    %   hasOverflow is true if a value does not fit into int64. MATLAB saturates
    %   int64 instead of overflowing, so VALUES is wrong in that case and must
    %   not be used.
    %
    %   See also pcore.internal.compressIntValues.

    arguments
        compressed (:,1) int64
    end

    values = cumsum(compressed);
    % A saturated sum no longer differs from its predecessor by the stored difference.
    hasOverflow = any(diff([int64(0); values]) ~= compressed);
end
