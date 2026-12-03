function [compressed, hasOverflow] = compressIntValues(values)
    %COMPRESSINTVALUES  Store integer values as differences to their predecessor.
    %
    %   [compressed, hasOverflow] = compressIntValues(values) implements
    %   CompressIntegerValues of the pcore specification. The first element is
    %   the difference to zero, i.e. the first value itself.
    %
    %   hasOverflow is true if a difference does not fit into int64. MATLAB
    %   saturates int64 instead of overflowing, so COMPRESSED is wrong in that
    %   case and must not be used.
    %
    %   See also pcore.internal.decompressIntValues.

    arguments
        values (:,1) int64
    end

    hasOverflow = false;
    if isempty(values)
        compressed = zeros(0, 1, "int64");
        return
    end
    deltas = diff(values);
    % A saturated difference no longer leads from a value to its successor.
    hasOverflow = any(values(1:end-1) + deltas ~= values(2:end));
    compressed = [values(1); deltas];
end
