function timestampsMs = datetimeToMs(time, name)
    %DATETIMETOMS  Convert datetime values to Unix timestamps in milliseconds.
    %
    %   timestampsMs = datetimeToMs(time, name) returns an int64 column with
    %   the milliseconds since 1970-01-01 UTC. Values without time zone count
    %   as UTC. NAME describes the values in the error message, e.g.
    %   "The timestamps".
    %
    %   pcore stores whole milliseconds. A value that is more than one
    %   microsecond away from a whole millisecond throws
    %   pcore:validation:wrongValue instead of being rounded, because pcore is
    %   lossless. Smaller deviations are rounded: datetime arithmetic such as
    %   t0 + seconds(0.01 * (0:n)) is off by some picoseconds, which is noise
    %   of the floating-point numbers and no information. The limit of one
    %   microsecond is a choice of this library: far above that noise and far
    %   below every time that a sensor resolves.
    %
    %   NaT throws pcore:validation:invalidData.

    arguments
        time datetime
        name (1,1) string
    end

    import pcore.internal.throwInvalidData
    import pcore.internal.throwWrongValue

    time = time(:);
    if any(isnat(time))
        throwInvalidData("%s must not contain NaT.", name);
    end
    timestampsMs = convertTo(time, "epochtime", TicksPerSecond=1000);
    % The epoch is interpreted in the given time zone, so zoned values are
    % compared with a UTC value and values without time zone with one without.
    restored = datetime(timestampsMs, ConvertFrom="epochtime", TicksPerSecond=1000);
    if time.TimeZone ~= ""
        restored.TimeZone = "UTC";
    end
    toleranceSec = 1e-6;
    if any(abs(seconds(time - restored)) > toleranceSec)
        throwWrongValue("%s must be whole milliseconds.", name);
    end
end
