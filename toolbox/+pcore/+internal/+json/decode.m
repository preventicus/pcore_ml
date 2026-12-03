function value = decode(text)
    %DECODE  Decode JSON without rounding 64-bit integers.
    %
    %   value = decode(text) works like jsondecode, but integers with 16 or
    %   more digits are returned as text with the prefix "@pcore-int64:" instead
    %   of a rounded double, because a double represents integers exactly only
    %   up to 2^53 (16 digits). Arrays that contain such an integer become cell
    %   arrays. Use toInt64 or toDouble to convert the affected fields.
    %
    %   See also pcore.internal.json.toInt64, pcore.internal.json.toDouble.

    arguments
        text (1,1) string
    end

    % The text is processed as char vector, because it is cut at character
    % positions and may be large.
    chars = char(text);
    % Either a complete JSON string, which is skipped, or a long integer that is
    % not part of a fraction or an exponent.
    pattern = "(?<quoted>""(?:[^""\\]|\\.)*"")|(?<![\w.])(?<big>-?\d{16,})(?![\d.eE])";
    [names, idxStarts, idxEnds] = regexp(chars, pattern, "names", "start", "end");
    % The token of the alternative that did not match is empty.
    isBig = ~cellfun(@isempty, {names.big});
    idxStarts = idxStarts(isBig);
    idxEnds = idxEnds(isBig);

    nBig = numel(idxStarts);
    if nBig > 0
        pieces = cell(1, 2 * nBig + 1);
        idxNext = 1;
        for idxBig = 1:nBig
            pieces{2 * idxBig - 1} = chars(idxNext:idxStarts(idxBig) - 1);
            pieces{2 * idxBig} = ['"@pcore-int64:', chars(idxStarts(idxBig):idxEnds(idxBig)), '"'];
            idxNext = idxEnds(idxBig) + 1;
        end
        pieces{end} = chars(idxNext:end);
        chars = [pieces{:}];
    end
    value = jsondecode(chars);
end
