import 'package:flutter/widgets.dart';

/// Responsive grid: 2 columns on phones, more on tablets.
SliverGridDelegate productGridDelegate(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  final columns = width >= 900 ? 4 : (width >= 600 ? 3 : 2);
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: columns,
    mainAxisSpacing: 14,
    crossAxisSpacing: 12,
    childAspectRatio: 0.6,
  );
}
