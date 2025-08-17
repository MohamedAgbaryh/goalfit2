class Coach {
  final String id;
  final String name;
  final int capacity;
  final int assignedCount;
  final bool active;

  Coach({
    required this.id,
    required this.name,
    required this.capacity,
    required this.assignedCount,
    required this.active,
  });

  factory Coach.fromMap(String id, Map<String, dynamic> data) {
    return Coach(
      id: id,
      name: (data['name'] ?? '') as String,
      capacity: (data['capacity'] ?? 0) as int,
      assignedCount: (data['assignedCount'] ?? 0) as int,
      active: (data['active'] ?? true) as bool,
    );
  }
}
