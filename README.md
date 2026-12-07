# pcore for MATLAB

MATLAB library for [pcore](https://github.com/preventicus/pcore), the Preventicus file format for
time-based sensor data (PPG, accelerometer, ECG). It implements version **2.3.0** of the
specification (see `.pcore-version`).

The library is plain MATLAB code. It needs no toolboxes, no Java, no Python and no compiled
files, so it can be used wherever MATLAB R2022b or newer runs.

## Features

- Read and write binary `*.pcore` files
- Compress and decompress data, with all validation rules of the specification
- Both JSON forms: the decompressed form of the TypeScript and C++ libraries, and the JSON
  representation of compressed data (protobuf JSON format)
- Conversion to and from `timetable`
- Summary of data (`pcore.inspect`)

## Installation

Download `pcore-<version>.mltbx` from the
[releases](https://github.com/preventicus/pcore_ml/releases) and open it in MATLAB, or install it
with

```matlab
matlab.addons.toolbox.installToolbox("pcore-2.3.0.mltbx")
```

The first two numbers of the version are those of the specification that the library
implements; the third counts the releases of this library.

Without the toolbox file, copy the folder `toolbox` and add it to the MATLAB path:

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

### Files

```matlab
pcore.write(pcore.compress(data), "recording.pcore");
data = pcore.decompress(pcore.read("recording.pcore"));
```

As in the pcore libraries for TypeScript and C++, files hold and return compressed data: the
`Data` message of `pcore.proto` as a struct (`dataPb`). `pcore.read` validates it according to the
specification. `pcore.write` decompresses and compresses it again before writing, because only
data that the library has compressed itself may be written: the file always satisfies all rules
and carries the version of this library. For content that is not in a file, `pcore.encode` and
`pcore.decode` convert to and from the bytes of a `*.pcore` file (`uint8` row).

`pcore.write` and `pcore.writeJson` replace a file as a whole: the content goes into a new file
next to it, which then takes its place, so a failed write leaves the old file intact. An existing
file keeps its permissions, and a symbolic link is followed (R2024b or newer; older releases
replace the link by a regular file). Two things that the TypeScript and C++ libraries do are not
possible in base MATLAB: a new file gets the default permissions of the system instead of being
readable by its owner only, and the content is not forced to the disk (no `fsync`). Restrict the
folder or the file yourself if the data needs it.

| Option of `pcore.read` and `pcore.decode` | Meaning |
|---|---|
| `Validate=false` | return the decoded data without validating it, to examine a file that the validation rejects |
| `MaxSizeInBytes=n` | reject larger input before it is read; set it for files from a source you do not control |

### Compress and decompress

```matlab
dataPb = pcore.compress(data);      % Data message of pcore.proto as a struct
data = pcore.decompress(dataPb);
```

Both functions validate their input according to the specification. Structurally inconsistent
data throws `pcore:validation:invalidData`, a value outside of its allowed range throws
`pcore:validation:wrongValue`. `pcore.validate(data)` only runs the checks.

Data carries the version of the specification it was written for (`pcoreVersion`) and the oldest
version whose libraries read it (`minReaderVersion`). `pcore.compress` sets both: the version this
library implements (`pcore.specVersion`) and 2.1.0. Data that needs another version is rejected
with `pcore:validation:unsupportedVersion`, before anything else is checked:

- Reading and decompressing need a supported `minReaderVersion` or, if the data has none, a
  supported `pcoreVersion`.
- `pcore.compress` needs a supported `pcoreVersion`. Data of a newer version that this library can
  read is therefore not saved again: only a library of that version does that.
- `pcore.write` and `pcore.encode` compress again, so the same holds for them. Data that was read
  from an older file is saved as data of this version; fields of a newer version that this
  library does not know are never written.
- JSON is a view: all data that may be read may be shown in both JSON forms, with its own
  versions. `pcore.decompress` also keeps both versions of the data that was read.

A version is supported if it has the same major number and not a higher minor number than
`pcore.specVersion`; the patch number is not compared. Data without version counts as 2.0.0.

Decompressed data is a struct:

| Field | Content |
|---|---|
| `metadata` | `timezoneOffsetMin`, `pcoreVersion`, `device`, `minReaderVersion`; or `[]` |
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
pcore.writeJson(dataPb, "recording.pcore.json", PrettyPrint=true);
dataPb = pcore.readJson("recording.pcore.json");
text = pcore.toJson(dataPb);
```

JSON is meant for inspecting data, debugging and testing. The only exchange format of pcore is
the binary `*.pcore` file: do not rely on the JSON of one library or version being read by
another.

This writes the decompressed JSON form that the pcore libraries for TypeScript and C++ also read
and write. 64-bit integers and doubles are written and read without loss.

The decompressed form is read as strictly as those libraries read it. `timestamps` and `values`
are lists of numbers, `wavelengthNm` and `channel` numbers, the metadata has the protobuf JSON
format; a value of another JSON type throws `pcore:validation:invalidData`, a number with a
fraction or out of range `pcore:validation:wrongValue`. An enum is its name without prefix in
capital letters (`"GREEN"`, `"X_COORDINATE"`); a value that has no name in this version is the
number itself (`99`). Any other text (`"green"`, `"COLOR_GREEN"`, `"99"`) is an unknown name and
rejected. The structs of decompressed data in MATLAB still accept both spellings.

Error messages name the field that is wrong, never its value, so that no health data or device
identifier gets into a log.

`Form="compressed"` writes the JSON representation of compressed data that the specification
defines, the [protobuf JSON format](https://protobuf.dev/programming-guides/json/) of the `Data`
message, which every protobuf library reads with `pcore.proto`:

```matlab
pcore.writeJson(dataPb, "recording.json", Form="compressed");
```

`pcore.readJson` and `pcore.fromJson` read both forms and return valid compressed data, like
`pcore.read`. `pcore.toJson` and `pcore.writeJson` also accept decompressed data for the
decompressed form and write it without validation, e.g. data of old files without sensor types.

### Summary

```matlab
info = pcore.inspect(dataPb)   % first and last timestamp, number of sections and values, sensors
```

## Development

Run the Code Analyzer and all tests with `buildtool`. The style rules are in
`resources/codeAnalyzerConfiguration.json`.

`tests/SpecTest.m` runs the 210 language-independent test cases of the specification. It looks
for a checkout of the [pcore repository](https://github.com/preventicus/pcore) at the tag of
`.pcore-version` in

1. the folder named by the environment variable `PCORE_SPEC_DIR`,
2. `build/pcore-spec`,
3. the folder `pcore` next to this project.

The folder `toolbox/+pcore/+pb` holds the protobuf classes of `pcore.proto` and their runtime
functions. They are generated by [matlab-protobuf](https://github.com/merschel/matlab-protobuf)
(version 1.0.0) and committed, so that users need neither the generator nor `protoc`. Do not edit
them; after a change of `pcore.proto` or for a new version of the generator, install it and run
`buildtool generate`. The runtime functions are under the BSD 3-Clause license in
`toolbox/+pcore/+pb/+runtime/LICENSE`.

Every pull request and every push to `main` runs `.github/workflows/checks.yml`: `buildtool` with
the newest MATLAB release on Linux, Windows and macOS, and the tests with R2022b.

`buildtool package` writes the toolbox file `release/pcore-<version>.mltbx`. For a release, merge
into the default branch, wait for the checks and push a tag `v<version>`, e.g. `v2.3.0`, then
`v2.3.1` for the next release for the same specification. `.github/workflows/release.yml` runs
all checks again (Linux, Windows, macOS and R2022b), builds the toolbox file and attaches it to a
draft release on GitHub, which you publish there.

## License

BSD 3-Clause, see [LICENSE](LICENSE).

MATLAB is a registered trademark of The MathWorks, Inc.
