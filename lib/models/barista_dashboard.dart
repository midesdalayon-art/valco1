class BaristaDashboard {
  const BaristaDashboard({
    required this.pendingCount,
    required this.inProgressCount,
    required this.readyCount,
    required this.completedToday,
  });

  final int pendingCount;
  final int inProgressCount;
  final int readyCount;
  final int completedToday;

  factory BaristaDashboard.fromJson(Map<String, dynamic> json) {
    return BaristaDashboard(
      pendingCount: int.tryParse(json['pending_count']?.toString() ?? '0') ?? 0,
      inProgressCount:
          int.tryParse(json['in_progress_count']?.toString() ?? '0') ?? 0,
      readyCount: int.tryParse(json['ready_count']?.toString() ?? '0') ?? 0,
      completedToday:
          int.tryParse(json['completed_today']?.toString() ?? '0') ?? 0,
    );
  }
}
