/// Constants copied from the Python reference (`ceph_landmarks`).
///
/// Keep these values byte-for-byte aligned with:
/// - `cerphalometry_landmarks/src/ceph_landmarks/inference.py`
/// - `cerphalometry_landmarks/src/ceph_landmarks/angles.py`
/// - `cerphalometry_landmarks/config.yaml`
library;

const List<String> kLandmarkNames = <String>[
  'A',
  'ANS',
  'Ar',
  'B',
  'Co',
  'Gn',
  'Go',
  'LIA',
  'LIT',
  'LMT',
  'LPM',
  'Li',
  'Ls',
  'Me',
  'N',
  'N`',
  'Or',
  'PNS',
  'Pn',
  'Po',
  'Pog',
  'Pog`',
  'R',
  'S',
  'Sn',
  'UIA',
  'UIT',
  'UMT',
  'UPM',
];

const Map<String, int> kLandmarkIndex = <String, int>{
  'S': 23,
  'N': 14,
  'A': 0,
  'B': 3,
  'Or': 16,
  'Po': 19,
  'Go': 6,
  'Me': 13,
  'Gn': 5,
  'U1': 26,
  'U1_root': 25,
  'L1': 12,
  'L1_root': 7,
  'Pog': 20,
};

/// Input names in the exact order used by the Python angle calculator.
const List<String> kAngleOrder = <String>[
  'SNA',
  'SNB',
  'ANB',
  'FMA',
  'IMPA',
  'FMIA',
  'U1-SN',
];

const Map<String, List<String>> kAngleInputs = <String, List<String>>{
  'SNA': <String>['S', 'N', 'A'],
  'SNB': <String>['S', 'N', 'B'],
  'ANB': <String>['S', 'N', 'A', 'B'],
  'FMA': <String>['Go', 'Me', 'Or', 'Po'],
  'IMPA': <String>['L1_root', 'L1', 'Go', 'Me'],
  'FMIA': <String>['L1_root', 'L1', 'Or', 'Po'],
  'U1-SN': <String>['U1_root', 'U1', 'S', 'N'],
};

const Map<String, String> kAngleFormulas = <String, String>{
  'SNA': 'acos(((S-N)·(A-N))/(|S-N|·|A-N|))',
  'SNB': 'acos(((S-N)·(B-N))/(|S-N|·|B-N|))',
  'ANB': 'round(SNA, 1) - round(SNB, 1)',
  'FMA': 'acute angle between vectors (Me-Go) and (Or-Po)',
  'IMPA': 'acute angle between vectors (L1-L1_root) and (Me-Go)',
  'FMIA': 'acute angle between vectors (L1-L1_root) and (Or-Po)',
  'U1-SN': 'acute angle between vectors (U1-U1_root) and (N-S)',
};

/// Advisory reference ranges from `config.yaml`. They are metadata only;
/// values are never labelled normal/abnormal.
const Map<String, List<double>> kNormalRanges = <String, List<double>>{
  'SNA': <double>[82.0, 88.0],
  'SNB': <double>[78.0, 84.0],
  'ANB': <double>[1.0, 5.0],
  'FMA': <double>[20.0, 30.0],
  'IMPA': <double>[85.0, 95.0],
  'FMIA': <double>[55.0, 70.0],
  'U1-SN': <double>[95.0, 110.0],
};

/// Broad sanity bounds from `config.yaml` (the config used by the local API).
/// Values outside these bounds are warned about and omitted.
const Map<String, List<double>> kValidRanges = <String, List<double>>{
  'SNA': <double>[40.0, 140.0],
  'SNB': <double>[30.0, 130.0],
  'ANB': <double>[-20.0, 60.0],
  'FMA': <double>[0.0, 80.0],
  'IMPA': <double>[30.0, 150.0],
  'FMIA': <double>[0.0, 120.0],
  'U1-SN': <double>[30.0, 160.0],
};

/// Anatomically stable cranial-base landmarks used for session alignment.
const List<int> kStableIndices = <int>[2, 14, 16, 17, 19, 23];
const List<String> kStableNames = <String>['Ar', 'N', 'Or', 'PNS', 'Po', 'S'];

const double kAngleSignificanceDeg = 2.0;
const double kThresholdPx = 10.0;
const double kThresholdMm = 2.0;

const int kInputSize = 768;
const int kHeatmapSize = 192;
const int kLandmarkCount = 29;

const List<double> kImageNetMean = <double>[0.485, 0.456, 0.406];
const List<double> kImageNetStd = <double>[0.229, 0.224, 0.225];

/// MD29 alternate model from the transform project.
const String kDefaultModelAsset = 'assets/models/landmarks-md29b.int8.onnx';
const String kDefaultModelName = 'landmarks-md29b.int8.onnx';
const String kModelRepo = 'MuhammadNabeelSh/cephalometry-landmarks';
const String kModelRevision = '00fd1d451281799b810d746510789f8387bad65f';
const String kModelLicense = 'CC-BY-4.0';
const String kResearchNotice =
    'Research use only, requires professional review.';
