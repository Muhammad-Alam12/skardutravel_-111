import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../../domain/entities/problem_report.dart';
import '../controllers/booking_detail_controller.dart';

/// Booking detail: "Report a problem" button and the status of earlier reports.
class ProblemReportsSection extends StatelessWidget {
  const ProblemReportsSection({super.key, required this.controller});
  final BookingDetailController controller;

  static Future<void> openForm(BookingDetailController c) async {
    final text = TextEditingController();
    await Get.bottomSheet(
      SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(Get.context!).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('report_problem'.tr, style: Theme.of(Get.context!).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text('report_problem_hint'.tr),
            const SizedBox(height: 12),
            TextField(
              key: const Key('problem_reason'),
              controller: text,
              autofocus: true,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(hintText: 'e.g. The room had no heating'),
            ),
            const SizedBox(height: 12),
            Obx(() => FilledButton.icon(
                  onPressed: c.reporting.value
                      ? null
                      : () async {
                          if (await c.reportProblem(text.text)) Get.back();
                        },
                  icon: const Icon(Icons.send),
                  label: Text('send'.tr),
                )),
          ]),
        ),
      ),
      backgroundColor: Theme.of(Get.context!).colorScheme.surface,
      isScrollControlled: true,
    );
  }

  @override
  Widget build(BuildContext context) => Obx(() {
        final items = controller.problems;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (items.isNotEmpty) ...[
            Text('problem_reports'.tr, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            for (final p in items) ProblemReportTile(report: p),
            const SizedBox(height: 8),
          ],
          if (!controller.hasOpenProblem)
            OutlinedButton.icon(
              onPressed: () => openForm(controller),
              icon: const Icon(Icons.report_problem_outlined),
              label: Text('report_problem'.tr),
            ),
        ]);
      });
}

class ProblemReportTile extends StatelessWidget {
  const ProblemReportTile({super.key, required this.report});
  final ProblemReport report;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(Fmt.dateTime(report.createdAt), style: t.bodySmall)),
            StatusChip(report.status),
          ]),
          const SizedBox(height: 6),
          Text(report.reason),
          if (report.resolution != null) ...[
            const SizedBox(height: 6),
            Text('Support: ${report.resolution}', style: TextStyle(color: Theme.of(context).colorScheme.primary)),
          ],
        ]),
      ),
    );
  }
}
