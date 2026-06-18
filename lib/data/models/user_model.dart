enum Gender {
  male,
  female;

  String get displayName {
    switch (this) {
      case Gender.male: return 'ذكر';
      case Gender.female: return 'أنثى';
    }
  }

  String get icon {
    switch (this) {
      case Gender.male: return '👨';
      case Gender.female: return '👩';
    }
  }

  static Gender? fromString(String? value) {
    if (value == null) return null;
    return Gender.values.firstWhere(
          (g) => g.name == value,
      orElse: () => Gender.male,
    );
  }
}

enum FitnessGoal {
  buildMuscle,
  loseFat,
  gainStrength,
  maintainWeight,
  generalFitness;

  String get displayName {
    switch (this) {
      case FitnessGoal.buildMuscle: return 'بناء عضلات';
      case FitnessGoal.loseFat: return 'فقدان الدهون';
      case FitnessGoal.gainStrength: return 'اكتساب القوة';
      case FitnessGoal.maintainWeight: return 'ثبات الوزن';
      case FitnessGoal.generalFitness: return 'لياقة عامة';
    }
  }

  String get icon {
    switch (this) {
      case FitnessGoal.buildMuscle: return '💪';
      case FitnessGoal.loseFat: return '🔥';
      case FitnessGoal.gainStrength: return '🏋️';
      case FitnessGoal.maintainWeight: return '⚖️';
      case FitnessGoal.generalFitness: return '🏃';
    }
  }

  String get description {
    switch (this) {
      case FitnessGoal.buildMuscle: return 'زيادة الكتلة العضلية والحجم';
      case FitnessGoal.loseFat: return 'حرق الدهون وإنقاص الوزن';
      case FitnessGoal.gainStrength: return 'زيادة القوة ورفع أوزان أكبر';
      case FitnessGoal.maintainWeight: return 'الحفاظ على الوزن واللياقة الحالية';
      case FitnessGoal.generalFitness: return 'تحسين الصحة العامة واللياقة';
    }
  }

  static FitnessGoal? fromString(String? value) {
    if (value == null) return null;
    return FitnessGoal.values.firstWhere(
          (g) => g.name == value,
      orElse: () => FitnessGoal.generalFitness,
    );
  }
}

enum AppLanguage {
  arabic,
  english;

  String get displayName {
    switch (this) {
      case AppLanguage.arabic: return 'العربية';
      case AppLanguage.english: return 'English';
    }
  }

  String get code {
    switch (this) {
      case AppLanguage.arabic: return 'ar';
      case AppLanguage.english: return 'en';
    }
  }

  String get flag {
    switch (this) {
      case AppLanguage.arabic: return '🇪🇬';
      case AppLanguage.english: return '🇺🇸';
    }
  }

  static AppLanguage fromString(String? value) {
    if (value == null) return AppLanguage.arabic;
    return AppLanguage.values.firstWhere(
          (l) => l.name == value || l.code == value,
      orElse: () => AppLanguage.arabic,
    );
  }
}

class UserModel {
  final String uid;
  final String email;
  final DateTime createdAt;
  final String username;
  final Gender? gender;
  final DateTime? birthday;
  final double? initialWeight;
  final double? targetWeight; // ⭐ جديد - الوزن المستهدف
  final double? height;
  final FitnessGoal? goal;
  final int? weeklyTarget;
  final AppLanguage language;
  final String? profileImageUrl;
  final String? localImagePath;

  const UserModel({
    required this.uid,
    required this.email,
    required this.createdAt,
    required this.username,
    this.gender,
    this.birthday,
    this.initialWeight,
    this.targetWeight, // ⭐
    this.height,
    this.goal,
    this.weeklyTarget,
    this.language = AppLanguage.arabic,
    this.profileImageUrl,
    this.localImagePath,
  });

  int? get age {
    if (birthday == null) return null;
    final now = DateTime.now();
    int age = now.year - birthday!.year;
    if (now.month < birthday!.month ||
        (now.month == birthday!.month && now.day < birthday!.day)) {
      age--;
    }
    return age;
  }

  /// حساب BMI من الوزن
  double? calculateBMI(double currentWeight) {
    if (height == null || height! <= 0) return null;
    final heightInMeters = height! / 100;
    return currentWeight / (heightInMeters * heightInMeters);
  }

  /// تصنيف BMI
  String getBMICategory(double bmi) {
    if (bmi < 18.5) return 'نحيف';
    if (bmi < 25) return 'طبيعي';
    if (bmi < 30) return 'زيادة وزن';
    if (bmi < 35) return 'سمنة درجة 1';
    if (bmi < 40) return 'سمنة درجة 2';
    return 'سمنة مفرطة';
  }

  /// ⭐ الوزن المثالي (Min - Max) بناءً على الطول
  /// BMI Range: 18.5 - 24.9
  ({double min, double max})? get idealWeightRange {
    if (height == null || height! <= 0) return null;
    final heightInMeters = height! / 100;
    final min = 18.5 * heightInMeters * heightInMeters;
    final max = 24.9 * heightInMeters * heightInMeters;
    return (min: min, max: max);
  }

  /// ⭐ هل المستخدم يحتاج لكسب/فقد وزن؟
  String? getWeightAdvice(double currentWeight) {
    final range = idealWeightRange;
    if (range == null) return null;

    if (currentWeight < range.min) {
      final diff = (range.min - currentWeight).toStringAsFixed(1);
      return 'محتاج تكسب $diff كجم على الأقل للوصول للوزن المثالي';
    } else if (currentWeight > range.max) {
      final diff = (currentWeight - range.max).toStringAsFixed(1);
      return 'محتاج تخس $diff كجم للوصول للوزن المثالي';
    } else {
      return '✅ وزنك في النطاق المثالي!';
    }
  }

  bool get isProfileComplete {
    return username.isNotEmpty &&
        gender != null &&
        birthday != null &&
        initialWeight != null &&
        height != null &&
        goal != null &&
        weeklyTarget != null;
  }

  String get name => username;

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'createdAt': createdAt.toIso8601String(),
      'username': username,
      'gender': gender?.name,
      'birthday': birthday?.toIso8601String(),
      'initialWeight': initialWeight,
      'targetWeight': targetWeight, // ⭐
      'height': height,
      'goal': goal?.name,
      'weeklyTarget': weeklyTarget,
      'language': language.name,
      'profileImageUrl': profileImageUrl,
      'localImagePath': localImagePath,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] as String? ?? '',
      email: map['email'] as String? ?? '',
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ?? DateTime.now(),
      username: map['username'] as String? ?? map['name'] as String? ?? 'مستخدم',
      gender: Gender.fromString(map['gender'] as String?),
      birthday: map['birthday'] != null
          ? DateTime.tryParse(map['birthday'] as String)
          : null,
      initialWeight: (map['initialWeight'] as num?)?.toDouble(),
      targetWeight: (map['targetWeight'] as num?)?.toDouble(), // ⭐
      height: (map['height'] as num?)?.toDouble(),
      goal: FitnessGoal.fromString(map['goal'] as String?),
      weeklyTarget: (map['weeklyTarget'] as num?)?.toInt(),
      language: AppLanguage.fromString(map['language'] as String?),
      profileImageUrl: map['profileImageUrl'] as String?,
      localImagePath: map['localImagePath'] as String?,
    );
  }

  UserModel copyWith({
    String? username,
    Gender? gender,
    DateTime? birthday,
    double? initialWeight,
    double? targetWeight, // ⭐
    double? height,
    FitnessGoal? goal,
    int? weeklyTarget,
    AppLanguage? language,
    String? profileImageUrl,
    String? localImagePath,
    bool clearProfileImage = false,
    bool clearLocalImage = false,
    bool clearTargetWeight = false, // ⭐
  }) {
    return UserModel(
      uid: uid,
      email: email,
      createdAt: createdAt,
      username: username ?? this.username,
      gender: gender ?? this.gender,
      birthday: birthday ?? this.birthday,
      initialWeight: initialWeight ?? this.initialWeight,
      targetWeight: clearTargetWeight ? null : (targetWeight ?? this.targetWeight), // ⭐
      height: height ?? this.height,
      goal: goal ?? this.goal,
      weeklyTarget: weeklyTarget ?? this.weeklyTarget,
      language: language ?? this.language,
      profileImageUrl: clearProfileImage ? null : (profileImageUrl ?? this.profileImageUrl),
      localImagePath: clearLocalImage ? null : (localImagePath ?? this.localImagePath),
    );
  }
}