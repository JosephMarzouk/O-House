import 'package:flutter/material.dart';

import '../l10n/localized_text.dart';
import '../models/assignment_item.dart';
import '../theme.dart';

/// Whether [items][index] opens a new category and so gets a heading above
/// it. Pure, unit-tested.
///
/// The server sends a checklist's items grouped by category in sort order,
/// uncategorised first, so a heading belongs wherever the category id
/// changes. An item with no category never gets one: old checklists, and
/// places whose admin never made categories, look exactly as before. The
/// heading is display only — progress and the submit gate count items, not
/// groups.
bool startsCategory(List<AssignmentItem> items, int index) {
  final id = items[index].categoryId;
  if (id == null) return false;
  return index == 0 || items[index - 1].categoryId != id;
}

/// A category's name over its questions, on the checklist and on the
/// submitted round. Styled as the task's Instructions box is (the same
/// surface, border and section label), so it reads as part of the page and
/// not as one more question to answer. The snapshot labels on the item are
/// used, in the reader's language with the other as fallback.
class CategoryHeader extends StatelessWidget {
  const CategoryHeader({super.key, required this.item});

  /// The first item of the category; its category_* columns name it.
  final AssignmentItem item;

  @override
  Widget build(BuildContext context) {
    final name = pickLocalized(context, item.categoryAr, item.categoryEn);
    return Semantics(
      header: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: kRadius,
          border: Border.all(color: AppColors.divider),
        ),
        child: Text(
          name.toUpperCase(),
          style: kSectionLabel.copyWith(
            fontSize: 12,
            height: 1.3,
            color: AppColors.cyanDark,
          ),
        ),
      ),
    );
  }
}
