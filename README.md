# pcore for MATLAB

MATLAB library for [pcore](https://github.com/preventicus/pcore), the Preventicus file format for
time-based sensor data (PPG, accelerometer, ECG). It implements version **2.1.0** of the
specification (see `.pcore-version`).

The library is plain MATLAB code. It needs no toolboxes, no Java, no Python and no compiled
files, so it can be used wherever MATLAB R2022b or newer runs.

## Status

| Feature | State |
|---|---|
| Compress and decompress data, with all validation rules of the specification | available |
| Decompressed JSON form (compatible with the TypeScript and C++ libraries) | available |
| Conversion to and from `timetable` | available |
| Summary of data (`pcore.inspect`) | available |
| Read and write binary `*.pcore` files | **not yet available** |
| JSON representation of compressed data (protobuf JSON format) | **not yet available** |

The binary codec will be generated from `pcore.proto` with
[matlab-protobuf](https://github.com/merschel/matlab-protobuf) and added as `toolbox/+pcore/+pb`.
`pcore.compress` and `pcore.decompress` already use the struct layout of the `Data` message, so
that the codec only has to convert this struct to and from bytes.

## Installation

Copy the folder `toolbox` and add it to the MATLAB path:

```matlab
addpath("path/to/pcore_ml/toolbox")
```

## Usage

### Create data

```matlab
timestamps = datetime(2023, 2, 7, 1, 19, 50, TimeZone="UTC") + milliseconds(0:40:160)';
ppg = pcore.ppgSensor(int64([38763; 38771; 38780; 38793; 38784]), Color="GREEN");
acc = pcore.accSensor([0.2; 0.4; 0.1; 0.3; 0.2], "EUCLIDEAN_DIFFERENCES_NORM");
data = pcore.makeData(timestamps, [ppg; acc], TimezoneOffsetMin=60);
```

Timestamps are Unix timestamps in milliseconds (UTC) or `datetime` values. All sensors of one
data set share the timestamps, so every sensor needs one value per timestamp.

Values with an integer class are stored as integers, values with a floating-point class as
doubles. Integers compress much better; convert them with `int64` if they arrive as doubles.

### Compress and decompress

```matlab
dataPb = pcore.compress(data);      % Data message of pcore.proto as a struct
data = pcore.decompress(dataPb);
```

Both functions validate their input according to the specification. Structurally inconsistent
data throws `pcore:validation:invalidData`, a value outside of its allowed range throws
`pcore:validation:wrongValue`. `pcore.validate(data)` only runs the checks.

Decompressed data is a struct:

| Field | Content |
|---|---|
| `metadata` | `timezoneOffsetMin`, `pcoreVersion`, `device`; or `[]` |
| `timestamps` | `int64` column, Unix timestamps in milliseconds |
| `sensors(k).values` | `int64` or `double` column |
| `sensors(k).photoplethysmograph` | `wavelengthNm` or `color` (`"RED"`, `"GREEN"`, `"BLUE"`), and `channel`; or `[]` |
| `sensors(k).accelerometer` | `type` (`"X_COORDINATE"`, ...) and `channel`; or `[]` |
| `sensors(k).electrocardiogram` | `channel`; or `[]` |

### Timetable

```matlab
sensorTable = pcore.toTimetable(data);                     % row times in UTC
sensorTable = pcore.toTimetable(data, TimeZone="recording"); % local time of the recording
data = pcore.fromTimetable(sensorTable);
```

The variables are named after the sensors, e.g. `ppg_green_0`, `ppg_530nm_1`, `acc_x_0`,
`acc_norm_0` or `ecg_2`. `pcore.fromTimetable` also accepts your own timetables if their
variables follow this naming.

### JSON

```matlab
pcore.writeJson(data, "recording.pcore.json", PrettyPrint=true);
data = pcore.readJson("recording.pcore.json");
text = pcore.toJson(data);
```

This is the decompressed JSON form that the pcore libraries for TypeScript and C++ also read and
write. 64-bit integers and doubles are written and read without loss.

### Summary

```matlab
info = pcore.inspect(dataPb)   % first and last timestamp, number of sections and values, sensors
```

## Development

Run the Code Analyzer and all tests with `buildtool`. The style rules are in
`resources/codeAnalyzerConfiguration.json`.

`tests/SpecTest.m` runs the 165 language-independent test cases of the specification. It looks
for a checkout of the [pcore repository](https://github.com/preventicus/pcore) at the tag of
`.pcore-version` in

1. the folder named by the environment variable `PCORE_SPEC_DIR`,
2. `build/pcore-spec`,
3. the folder `pcore` next to this project.

MATLAB is a registered trademark of The MathWorks, Inc.
