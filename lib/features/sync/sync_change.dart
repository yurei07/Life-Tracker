class SyncChange {
  const SyncChange({
    required this.table,
    required this.id,
    required this.changedAt,
    required this.deleted,
    required this.data,
  });

  factory SyncChange.fromJson(Map<String, dynamic> json) {
    return SyncChange(
      table: json['table'] as String,
      id: json['id'] as String,
      changedAt: json['changedAt'] as int,
      deleted: json['deleted'] as bool? ?? false,
      data: Map<String, dynamic>.from(json['data'] as Map),
    );
  }

  final String table;
  final String id;
  final int changedAt;
  final bool deleted;
  final Map<String, dynamic> data;

  Map<String, dynamic> toJson() => {
    'table': table,
    'id': id,
    'changedAt': changedAt,
    'deleted': deleted,
    'data': data,
  };
}
