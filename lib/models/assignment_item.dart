/// One answer a `choice` item offers (assignment_items.options, a jsonb list
/// of `{id, text_en, text_ar}` the server copied from the place's question).
/// The answer sent for a pick is [id], never the label: the label can be
/// edited on the portal later, the id is what `correct: {"in": [...]}` names.
class ChoiceOption {
  const ChoiceOption({
    required this.id,
    required this.textEn,
    required this.textAr,
  });

  final String id;
  final String textEn;
  final String textAr;

  /// Null for an entry with no id: there is nothing it could send, so it is
  /// left out rather than shown as a button that answers ''.
  static ChoiceOption? tryParse(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    if (id == null || '$id'.isEmpty) return null;
    return ChoiceOption(
      id: '$id',
      textEn: json['text_en'] as String? ?? '',
      textAr: json['text_ar'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'text_en': textEn,
    'text_ar': textAr,
  };
}

/// Mirrors public.assignment_items. Field names match the DB column names
/// (and, in turn, the templates.items JSON keys) exactly on purpose — see
/// §2 of the plan.
class AssignmentItem {
  final String id;
  final String assignmentId;
  final String textEn;
  final String textAr;

  /// yesno | pass_fail | number | text | choice. Picks the answer control
  /// (subtask_tile.dart) and the answer's wire shape (normalizeAnswer).
  final String type;
  final bool critical; // display emphasis only — does not gate submission
  final bool requiresPhoto; // this is what submit_assignment() enforces
  final int sortOrder;

  /// pending | done | rejected | follow_up. follow_up is mark_item_done()'s
  /// verdict on an answer that missed [correct] (0013): answered, but wrong.
  final String status;
  final DateTime? doneAt;
  final String? note;
  final String? rejectNote;
  final List<String> photoPaths;

  /// The latest answer given — 'yes'|'no', 'pass'|'fail', a number as text,
  /// or free text. Null on anything ticked before 0013 captured answers.
  final String? answer;

  /// `{"eq": ...}`, `{"min": n, "max": n}`, or for a choice item
  /// `{"in": [optionId, ...]}` (the acceptable picks), or null for no rule.
  /// Judged server-side only (answer_ok() in 0013); the app reads it for one
  /// thing, telling a flagged item what was expected (formatCorrect). Kept as
  /// the raw map: `in` needs the item's [options] to mean anything.
  final Map<String, dynamic>? correct;

  /// The first wrong answer and when it was given. Kept after a re-answer
  /// clears the flag, as the history of what was fixed.
  final String? flaggedAnswer;
  final DateTime? flaggedAt;

  /// A `choice` item's answers, in the order the admin listed them. Empty for
  /// every other type, and on rows from an API older than build 5.
  final List<ChoiceOption> options;

  /// The question's category on its place (templates.categories), copied
  /// onto the row when the checklist was made, so a later rename on the
  /// portal never relabels work already done. All null = uncategorised: no
  /// heading. The server sends the items grouped by category in sort order
  /// (uncategorised first), so the screens only start a heading where the
  /// id changes.
  final String? categoryId;
  final String? categoryEn;
  final String? categoryAr;

  /// When the server's nightly job deleted this question's photos and videos
  /// (evidence over 3 months old, 26 Nov). The screens say "Photo removed after
  /// 3 months" instead of showing nothing, as if none was ever taken.
  final DateTime? mediaPurgedAt;

  const AssignmentItem({
    required this.id,
    required this.assignmentId,
    required this.textEn,
    required this.textAr,
    required this.type,
    required this.critical,
    required this.requiresPhoto,
    required this.sortOrder,
    required this.status,
    required this.doneAt,
    required this.note,
    required this.rejectNote,
    required this.photoPaths,
    this.answer,
    this.correct,
    this.flaggedAnswer,
    this.flaggedAt,
    this.options = const [],
    this.categoryId,
    this.categoryEn,
    this.categoryAr,
    this.mediaPurgedAt,
  });

  bool get isSatisfied =>
      status == 'done' && (!requiresPhoto || photoPaths.isNotEmpty);

  /// Answered wrong against [correct]. Open for a new answer again, and what
  /// holds the round in follow_up until it is re-answered right.
  bool get isFollowUp => status == 'follow_up';

  factory AssignmentItem.fromJson(Map<String, dynamic> json) => AssignmentItem(
    id: json['id'] as String,
    assignmentId: json['assignment_id'] as String,
    textEn: json['text_en'] as String? ?? '',
    textAr: json['text_ar'] as String? ?? '',
    type: json['type'] as String? ?? 'yesno',
    critical: json['critical'] as bool? ?? false,
    requiresPhoto: json['requires_photo'] as bool? ?? false,
    sortOrder: json['sort_order'] as int? ?? 0,
    status: json['status'] as String? ?? 'pending',
    doneAt: json['done_at'] == null
        ? null
        : DateTime.parse(json['done_at'] as String),
    note: json['note'] as String?,
    rejectNote: json['reject_note'] as String?,
    photoPaths: (json['photo_paths'] as List<dynamic>? ?? const [])
        .map((e) => e as String)
        .toList(),
    answer: json['answer'] as String?,
    // A rule that is not an object is malformed, and answer_ok() never flags
    // on one — so it reads as no rule here too, rather than a failed cast
    // throwing inside refreshFromServer and blanking the whole task list.
    correct: json['correct'] is Map
        ? Map<String, dynamic>.from(json['correct'] as Map)
        : null,
    flaggedAnswer: json['flagged_answer'] as String?,
    flaggedAt: json['flagged_at'] == null
        ? null
        : DateTime.parse(json['flagged_at'] as String),
    // Not a list (null on old rows, or malformed) reads as no options, for the
    // same reason as `correct` above: one bad row must not blank the list.
    options: json['options'] is List
        ? [for (final o in json['options'] as List) ?ChoiceOption.tryParse(o)]
        : const [],
    categoryId: json['category_id'] as String?,
    categoryEn: json['category_en'] as String?,
    categoryAr: json['category_ar'] as String?,
    mediaPurgedAt: DateTime.tryParse(json['media_purged_at'] as String? ?? ''),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'assignment_id': assignmentId,
    'text_en': textEn,
    'text_ar': textAr,
    'type': type,
    'critical': critical,
    'requires_photo': requiresPhoto,
    'sort_order': sortOrder,
    'status': status,
    'done_at': doneAt?.toIso8601String(),
    'note': note,
    'reject_note': rejectNote,
    'photo_paths': photoPaths,
    'answer': answer,
    'correct': correct,
    'flagged_answer': flaggedAnswer,
    'flagged_at': flaggedAt?.toIso8601String(),
    // The offline cache is this map: whatever is left out here is gone the
    // next time the round is read from the phone instead of the server.
    'options': [for (final o in options) o.toJson()],
    'category_id': categoryId,
    'category_en': categoryEn,
    'category_ar': categoryAr,
    'media_purged_at': mediaPurgedAt?.toIso8601String(),
  };
}
