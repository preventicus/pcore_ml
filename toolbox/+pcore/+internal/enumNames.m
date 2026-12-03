function [names, prefix] = enumNames(kind)
    %ENUMNAMES  Names of a proto enum in the order of their numbers.
    %
    %   [names, prefix] = enumNames(kind) returns the names of the enum without
    %   their common PREFIX. names(k) belongs to the enum number k-1. KIND is
    %   "color" for Photoplethysmograph.Color and "accelerometerType" for
    %   Accelerometer.Type of pcore.proto.

    arguments
        kind (1,1) string {mustBeMember(kind, ["color", "accelerometerType"])}
    end

    if kind == "color"
        names = ["UNSPECIFIED", "GREEN", "RED", "BLUE"];
        prefix = "COLOR_";
    else
        names = ["UNSPECIFIED", "X_COORDINATE", "Y_COORDINATE", "Z_COORDINATE", ...
            "EUCLIDEAN_DIFFERENCES_NORM"];
        prefix = "TYPE_";
    end
end
