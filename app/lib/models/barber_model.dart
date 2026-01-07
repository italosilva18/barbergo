/// Model representing a work schedule for a specific day of the week
class WorkSchedule {
  final int id;
  final int barberId;
  final int dayOfWeek; // 0 = Sunday, 1 = Monday, ..., 6 = Saturday
  final String startTime; // Format: "HH:mm"
  final String endTime; // Format: "HH:mm"
  final String? breakStartTime; // Format: "HH:mm" or null if no break
  final String? breakEndTime; // Format: "HH:mm" or null if no break
  final bool isWorkingDay;

  WorkSchedule({
    this.id = 0,
    this.barberId = 0,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    this.breakStartTime,
    this.breakEndTime,
    this.isWorkingDay = true,
  });

  factory WorkSchedule.fromJson(Map<String, dynamic> json) {
    return WorkSchedule(
      id: json['ID'] ?? json['id'] ?? 0,
      barberId: json['barber_id'] ?? 0,
      dayOfWeek: json['day_of_week'] ?? 0,
      startTime: json['start_time'] ?? '09:00',
      endTime: json['end_time'] ?? '18:00',
      breakStartTime: json['break_start_time'],
      breakEndTime: json['break_end_time'],
      isWorkingDay: json['is_working_day'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'day_of_week': dayOfWeek,
      'start_time': startTime,
      'end_time': endTime,
      'break_start_time': breakStartTime,
      'break_end_time': breakEndTime,
      'is_working_day': isWorkingDay,
    };
  }

  String get dayName {
    const days = [
      'Domingo',
      'Segunda-feira',
      'Terca-feira',
      'Quarta-feira',
      'Quinta-feira',
      'Sexta-feira',
      'Sabado',
    ];
    return days[dayOfWeek];
  }

  String get shortDayName {
    const days = ['Dom', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sab'];
    return days[dayOfWeek];
  }

  String get workingHours {
    if (!isWorkingDay) return 'Folga';
    if (breakStartTime != null && breakEndTime != null) {
      return '$startTime - $breakStartTime | $breakEndTime - $endTime';
    }
    return '$startTime - $endTime';
  }

  WorkSchedule copyWith({
    int? id,
    int? barberId,
    int? dayOfWeek,
    String? startTime,
    String? endTime,
    String? breakStartTime,
    String? breakEndTime,
    bool? isWorkingDay,
  }) {
    return WorkSchedule(
      id: id ?? this.id,
      barberId: barberId ?? this.barberId,
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      breakStartTime: breakStartTime ?? this.breakStartTime,
      breakEndTime: breakEndTime ?? this.breakEndTime,
      isWorkingDay: isWorkingDay ?? this.isWorkingDay,
    );
  }
}

/// Model representing a barber
class Barber {
  final int id;
  final int userId;
  final String name;
  final String email;
  final String? phone;
  final List<String> specialties;
  final String bio;
  final String? profileImage;
  final bool isActive;
  final double rating;
  final int totalRatings;
  final List<WorkSchedule> workSchedules;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Barber({
    required this.id,
    required this.userId,
    required this.name,
    required this.email,
    this.phone,
    this.specialties = const [],
    this.bio = '',
    this.profileImage,
    this.isActive = true,
    this.rating = 0.0,
    this.totalRatings = 0,
    this.workSchedules = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory Barber.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic value) {
      if (value == null) return null;
      if (value is int) return DateTime.fromMillisecondsSinceEpoch(value * 1000);
      if (value is String) return DateTime.tryParse(value);
      return null;
    }

    List<String> parseSpecialties(dynamic value) {
      if (value == null) return [];
      if (value is List) {
        return value.map((e) => e.toString()).toList();
      }
      if (value is String && value.isNotEmpty) {
        return value.split(',').map((e) => e.trim()).toList();
      }
      return [];
    }

    List<WorkSchedule> parseSchedules(dynamic value) {
      if (value == null) return [];
      if (value is List) {
        return value.map((e) => WorkSchedule.fromJson(e)).toList();
      }
      return [];
    }

    return Barber(
      id: json['ID'] ?? json['id'] ?? 0,
      userId: json['user_id'] ?? json['UserID'] ?? 0,
      name: json['name'] ?? json['user']?['name'] ?? json['User']?['name'] ?? '',
      email: json['email'] ?? json['user']?['email'] ?? json['User']?['email'] ?? '',
      phone: json['phone'] ?? json['user']?['phone'] ?? json['User']?['phone'],
      specialties: parseSpecialties(json['specialties']),
      bio: json['bio'] ?? '',
      profileImage: json['profile_image'] ?? json['profileImage'],
      isActive: json['is_active'] ?? json['isActive'] ?? true,
      rating: (json['rating'] ?? 0.0).toDouble(),
      totalRatings: json['total_ratings'] ?? json['totalRatings'] ?? 0,
      workSchedules: parseSchedules(json['work_schedules'] ?? json['workSchedules']),
      createdAt: parseDate(json['CreatedAt'] ?? json['created_at']),
      updatedAt: parseDate(json['UpdatedAt'] ?? json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'specialties': specialties,
      'bio': bio,
      'profile_image': profileImage,
      'is_active': isActive,
    };
  }

  Map<String, dynamic> toCreateJson() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'specialties': specialties,
      'bio': bio,
      'profile_image': profileImage,
      'is_active': isActive,
    };
  }

  String get formattedRating => rating.toStringAsFixed(1);

  String get initials {
    final parts = name.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : 'B';
  }

  String get specialtiesText {
    if (specialties.isEmpty) return 'Sem especialidades';
    return specialties.join(', ');
  }

  bool get hasProfileImage => profileImage != null && profileImage!.isNotEmpty;

  Barber copyWith({
    int? id,
    int? userId,
    String? name,
    String? email,
    String? phone,
    List<String>? specialties,
    String? bio,
    String? profileImage,
    bool? isActive,
    double? rating,
    int? totalRatings,
    List<WorkSchedule>? workSchedules,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Barber(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      specialties: specialties ?? this.specialties,
      bio: bio ?? this.bio,
      profileImage: profileImage ?? this.profileImage,
      isActive: isActive ?? this.isActive,
      rating: rating ?? this.rating,
      totalRatings: totalRatings ?? this.totalRatings,
      workSchedules: workSchedules ?? this.workSchedules,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Model for available time slots
class TimeSlot {
  final String time;
  final bool isAvailable;

  TimeSlot({
    required this.time,
    this.isAvailable = true,
  });

  factory TimeSlot.fromJson(Map<String, dynamic> json) {
    return TimeSlot(
      time: json['time'] ?? '',
      isAvailable: json['is_available'] ?? json['isAvailable'] ?? true,
    );
  }
}

/// Model for barber availability response
class BarberAvailability {
  final int barberId;
  final DateTime date;
  final List<TimeSlot> slots;
  final WorkSchedule? schedule;

  BarberAvailability({
    required this.barberId,
    required this.date,
    this.slots = const [],
    this.schedule,
  });

  factory BarberAvailability.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic value) {
      if (value == null) return DateTime.now();
      if (value is int) return DateTime.fromMillisecondsSinceEpoch(value * 1000);
      if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
      return DateTime.now();
    }

    List<TimeSlot> parseSlots(dynamic value) {
      if (value == null) return [];
      if (value is List) {
        return value.map((e) {
          if (e is String) {
            return TimeSlot(time: e, isAvailable: true);
          }
          return TimeSlot.fromJson(e);
        }).toList();
      }
      return [];
    }

    return BarberAvailability(
      barberId: json['barber_id'] ?? 0,
      date: parseDate(json['date']),
      slots: parseSlots(json['slots'] ?? json['available_slots']),
      schedule: json['schedule'] != null
          ? WorkSchedule.fromJson(json['schedule'])
          : null,
    );
  }

  List<TimeSlot> get availableSlots =>
      slots.where((s) => s.isAvailable).toList();

  bool get hasAvailability => availableSlots.isNotEmpty;
}
