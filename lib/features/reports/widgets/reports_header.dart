import 'package:flutter/material.dart';
import 'package:odf_ai/core/widgets/page_header.dart';

class ReportsHeader extends StatelessWidget {
  const ReportsHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return const PageHeader(
      title: 'Reports',
      subtitle: 'Browse saved session reports.',
    );
  }
}
