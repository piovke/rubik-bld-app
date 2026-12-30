enum CubeViewMode {
  view3d('3D'),
  view2d('2D');

  const CubeViewMode(this.label);
  final String label;
}

class AppSettings {
  const AppSettings({
    this.isDarkMode = true,
    this.preferredViewMode = CubeViewMode.view3d,
    this.languageCode = 'en',
    this.settingsVersion = 2,
    // Module 1: Speffz Reflex
    this.reflexMode = 'colorsToLetter',
    this.reflexPieceFilter = 'edges',
    this.reflexSetFilter = 'adaptive',
    // Module 2: Setup Trainer
    this.setupPieceType = 'edge',
    this.setupShowCube = true,
    // Module 3: Tracing
    this.tracingScope = 'edgesOnly',
    this.tracingFilter = 'random',
    this.showBudgetCounterDefault = true,
    this.tracingFingerMarkers = true,
    this.showParityWarningDefault = true,
    this.tracingDictHints = false,
    // Module 5: Mental BLD
    this.mentalScope = 'full',
  });

  final bool isDarkMode;
  final CubeViewMode preferredViewMode;
  final String languageCode;
  final int settingsVersion;

  final String reflexMode;
  final String reflexPieceFilter;
  final String reflexSetFilter;

  final String setupPieceType;
  final bool setupShowCube;

  final String tracingScope;
  final String tracingFilter;
  final bool showBudgetCounterDefault;
  final bool tracingFingerMarkers;
  final bool showParityWarningDefault;
  final bool tracingDictHints;

  final String mentalScope;

  AppSettings copyWith({
    bool? isDarkMode,
    CubeViewMode? preferredViewMode,
    String? languageCode,
    int? settingsVersion,
    String? reflexMode,
    String? reflexPieceFilter,
    String? reflexSetFilter,
    String? setupPieceType,
    bool? setupShowCube,
    String? tracingScope,
    String? tracingFilter,
    bool? showBudgetCounterDefault,
    bool? tracingFingerMarkers,
    bool? showParityWarningDefault,
    bool? tracingDictHints,
    String? mentalScope,
  }) =>
      AppSettings(
        isDarkMode: isDarkMode ?? this.isDarkMode,
        preferredViewMode: preferredViewMode ?? this.preferredViewMode,
        languageCode: languageCode ?? this.languageCode,
        settingsVersion: settingsVersion ?? this.settingsVersion,
        reflexMode: reflexMode ?? this.reflexMode,
        reflexPieceFilter: reflexPieceFilter ?? this.reflexPieceFilter,
        reflexSetFilter: reflexSetFilter ?? this.reflexSetFilter,
        setupPieceType: setupPieceType ?? this.setupPieceType,
        setupShowCube: setupShowCube ?? this.setupShowCube,
        tracingScope: tracingScope ?? this.tracingScope,
        tracingFilter: tracingFilter ?? this.tracingFilter,
        showBudgetCounterDefault:
            showBudgetCounterDefault ?? this.showBudgetCounterDefault,
        tracingFingerMarkers: tracingFingerMarkers ?? this.tracingFingerMarkers,
        showParityWarningDefault:
            showParityWarningDefault ?? this.showParityWarningDefault,
        tracingDictHints: tracingDictHints ?? this.tracingDictHints,
        mentalScope: mentalScope ?? this.mentalScope,
      );

  Map<String, dynamic> toJson() => {
        'v': settingsVersion,
        'isDarkMode': isDarkMode,
        'preferredViewMode': preferredViewMode.name,
        'languageCode': languageCode,
        'reflexMode': reflexMode,
        'reflexPieceFilter': reflexPieceFilter,
        'reflexSetFilter': reflexSetFilter,
        'setupPieceType': setupPieceType,
        'setupShowCube': setupShowCube,
        'tracingScope': tracingScope,
        'tracingFilter': tracingFilter,
        'showBudgetCounterDefault': showBudgetCounterDefault,
        'tracingFingerMarkers': tracingFingerMarkers,
        'showParityWarningDefault': showParityWarningDefault,
        'tracingDictHints': tracingDictHints,
        'mentalScope': mentalScope,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final version = (json['v'] as num?)?.toInt() ?? 1;
    return AppSettings(
      isDarkMode: json['isDarkMode'] as bool? ?? true,
      preferredViewMode: json['preferredViewMode'] == 'view2d'
          ? CubeViewMode.view2d
          : CubeViewMode.view3d,
      languageCode: json['languageCode'] as String? ?? 'en',
      settingsVersion: 2,
      reflexMode: json['reflexMode'] as String? ?? 'colorsToLetter',
      reflexPieceFilter: json['reflexPieceFilter'] as String? ?? 'edges',
      reflexSetFilter: version < 2
          ? 'adaptive'
          : (json['reflexSetFilter'] as String? ?? 'adaptive'),
      setupPieceType: json['setupPieceType'] as String? ?? 'edge',
      setupShowCube: json['setupShowCube'] as bool? ?? true,
      tracingScope: json['tracingScope'] as String? ?? 'edgesOnly',
      tracingFilter: json['tracingFilter'] as String? ?? 'random',
      showBudgetCounterDefault:
          json['showBudgetCounterDefault'] as bool? ?? true,
      tracingFingerMarkers: json['tracingFingerMarkers'] as bool? ?? true,
      showParityWarningDefault:
          json['showParityWarningDefault'] as bool? ?? true,
      tracingDictHints: json['tracingDictHints'] as bool? ?? false,
      mentalScope: json['mentalScope'] as String? ?? 'full',
    );
  }
}
