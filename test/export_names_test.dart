import 'package:flutter_test/flutter_test.dart';
import 'package:penny_ledger/models/expense.dart';
import 'package:penny_ledger/services/csv_export_service.dart';
import 'package:penny_ledger/services/pdf_report_service.dart';

void main() {
  final paid = Expense(
    id: '1',
    amount: 349,
    category: 'Food',
    date: DateTime(2026, 11, 3),
    note: 'Lunch',
    paymentMethod: 'GPay',
    personName: 'Hotel Saravana',
  );
  final received = Expense(
    id: '2',
    amount: 5000,
    category: 'Salary',
    date: DateTime(2026, 11, 4),
    note: '',
    type: TransactionType.income,
    personName: 'Acme Ltd',
  );

  test('the PDF report prints who the money was paid to or received from', () async {
    // Uncompressed, so the text of the page can be read straight from the file.
    final bytes = await PdfReportService().buildPdf(
      title: 'PennyLedger Report',
      subtitle: 'November 2026',
      transactions: [paid, received],
      currencyCode: 'INR',
      compress: false,
    );
    // Each word is written as its own [(word)]TJ; read them back in order.
    final text = RegExp(r'\[\((.*?)\)\]TJ').allMatches(String.fromCharCodes(bytes)).map((m) => m.group(1)).join(' ');

    expect(text, contains('Paid to / Received from'));
    expect(text, contains('Hotel Saravana'));
    expect(text, contains('Acme Ltd'));
  });

  test('the CSV has a Paid To / Received From column with the names', () {
    final lines = CsvExportService.buildCsv([paid, received], const {}).trim().split('\n');

    expect(lines.first, 'Date,Category,Type,Amount,Payment Method,Paid To / Received From,Group,Note');
    // Newest first: the salary row, then the lunch row.
    expect(lines[1], contains('"Acme Ltd"'));
    expect(lines[2], contains('"Hotel Saravana"'));
    expect(lines[2], contains('"Lunch"'));
  });

  test('names with quotes or commas stay in their own column', () {
    final tricky = Expense(
      id: '3',
      amount: 10,
      category: 'Other',
      date: DateTime(2026, 11, 5),
      note: '',
      personName: 'Ravi, "Kumar"',
    );
    final line = CsvExportService.buildCsv([tricky], const {}).trim().split('\n')[1];
    expect(line, contains('"Ravi, ""Kumar"""'));
  });
}
