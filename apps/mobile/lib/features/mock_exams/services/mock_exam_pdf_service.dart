import 'package:flutter/services.dart';
import '../models/mock_exam_models.dart';
import 'mock_exam_pdf_builder.dart';

/// Invokes Android's native PrintManager / Save-as-PDF sheet with offline KaTeX
/// rendering and the dark transparent Acedex print logo.
class MockExamPdfService {
  MockExamPdfService._internal();
  static final MockExamPdfService instance = MockExamPdfService._internal();

  static const MethodChannel _channel =
      MethodChannel('com.aymen.acedex/mock_exam_pdf');

  Future<bool> printExam(
    MockExamPaper paper, {
    required MockExamPdfMode mode,
  }) async {
    final html = MockExamPdfBuilder.buildHtml(paper, mode: mode);
    final suffix = switch (mode) {
      MockExamPdfMode.paperOnly => 'Paper',
      MockExamPdfMode.paperWithKey => 'Full',
      MockExamPdfMode.answerKeyOnly => 'Key',
    };
    final jobName = '${paper.examCode}-$suffix';

    try {
      final result = await _channel.invokeMethod<bool>('printHtmlToPdf', {
        'html': html,
        'jobName': jobName,
      });
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
