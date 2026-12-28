function bytes = writeScalar(tag, value, type)
    %WRITESCALAR  Encode a singular field.
    %
    %   bytes = writeScalar(tag, value, type) returns the encoded TAG followed
    %   by the encoding of VALUE for the field type TYPE, as uint8 row. TYPE is
    %   a field type of the proto language, "enum" for enum fields. Text is
    %   written as UTF-8. A VALUE that is not one value of the field throws
    %   protobuf:message:invalidValue, see checkSingular and rejectNaN.
    %
    %   See also pcore.pb.runtime.writePacked, pcore.pb.runtime.writeRepeated.

    % Copyright (c) 2026, merschel. SPDX-License-Identifier: BSD-3-Clause

    arguments
        tag (1,:) uint8
        value
        type (1,1) string
    end

    import pcore.pb.runtime.checkSingular
    import pcore.pb.runtime.encodeValues
    import pcore.pb.runtime.rejectNaN
    import pcore.pb.runtime.writeDelimited

    checkSingular(value, type);
    if type == "string"
        bytes = writeDelimited(tag, reshape(unicode2native(char(value), "UTF-8"), 1, []));
    elseif type == "bytes"
        rejectNaN(value, type);
        bytes = writeDelimited(tag, reshape(uint8(value), 1, []));
    else
        bytes = [tag, encodeValues(value, type)];
    end
end
