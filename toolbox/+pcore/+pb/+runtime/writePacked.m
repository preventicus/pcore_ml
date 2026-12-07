function bytes = writePacked(tag, numbers, type)
    %WRITEPACKED  Encode a repeated numeric field in packed form.
    %
    %   bytes = writePacked(tag, numbers, type) returns the encoded TAG, the
    %   length of the payload and the NUMBERS one after the other, as uint8 row.
    %   TAG must carry the wire type 2. An empty field is not written at all,
    %   so the result is empty then.
    %
    %   See also pcore.pb.runtime.writeScalar, pcore.pb.runtime.writeRepeated.

    % Copyright (c) 2026, merschel. SPDX-License-Identifier: BSD-3-Clause

    arguments
        tag (1,:) uint8
        numbers {mustBeNumericOrLogical}
        type (1,1) string
    end

    import pcore.pb.runtime.encodeValues
    import pcore.pb.runtime.writeDelimited

    if isempty(numbers)
        bytes = zeros(1, 0, "uint8");
    else
        bytes = writeDelimited(tag, encodeValues(numbers, type));
    end
end
