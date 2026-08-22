// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

void downloadCsvFile(List<int> bytes, String filename) {
  final blob = html.Blob([bytes], 'text/csv');
  final url = html.Url.createObjectUrlFromBlob(blob);
  html.AnchorElement(href: url)
    ..setAttribute(
      'download',
      '${filename}_${DateTime.now().millisecondsSinceEpoch}.csv',
    )
    ..click();
  html.Url.revokeObjectUrl(url);
}
