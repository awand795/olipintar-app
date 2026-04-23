import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:excel/excel.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/app_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final vehicle = ref.watch(currentVehicleProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan & Fitur')),
      body: ListView(
        children: [
          const ListTile(
            title: Text(
              'Tampilan',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          SwitchListTile(
            title: const Text('Mode Gelap'),
            secondary: const Icon(Icons.dark_mode),
            value: themeMode == ThemeMode.dark,
            onChanged: (val) {
              ref.read(themeModeProvider.notifier).setThemeMode(val ? ThemeMode.dark : ThemeMode.light);
            },

          ),
          const Divider(),
          const ListTile(
            title: Text(
              'Data & Laporan',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
            title: const Text('Export PDF (Service Record)'),
            onTap: () => _exportPDF(context, ref),
          ),
          ListTile(
            leading: const Icon(Icons.table_chart, color: Colors.green),
            title: const Text('Export Excel (Laporan Biaya)'),
            onTap: () => _exportExcel(context, ref),
          ),
          const Divider(),
          const ListTile(
            title: Text(
              'Kendaraan',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.garage),
            title: const Text('Detail Garage (Spesifikasi Teknis)'),
            onTap: () {
              // Navigate to garage details
            },
          ),
          ListTile(
            leading: const Icon(Icons.add_circle_outline),
            title: const Text('Tambah Kendaraan Baru'),
            onTap: () {
              // Navigate to vehicle setup
            },
          ),
        ],
      ),
    );
  }

  Future<void> _exportPDF(BuildContext context, WidgetRef ref) async {
    final vehicle = ref.read(currentVehicleProvider);
    if (vehicle == null) return;

    final logs = await ref.read(maintenanceLogsProvider(vehicle.id).future);

    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Laporan Perawatan Kendaraan - OliPintar',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text(
                'Kendaraan: ${vehicle.brand} ${vehicle.model} (${vehicle.plateNumber})',
              ),
              pw.SizedBox(height: 20),
              pw.Table.fromTextArray(
                headers: ['Tanggal', 'Bengkel', 'Oli', 'Biaya', 'KM'],
                data: logs
                    .map(
                      (l) => [
                        l.date.toString().substring(0, 10),
                        l.workshopName,
                        l.oilBrand,
                        l.cost.toString(),
                        l.odometer.toString(),
                      ],
                    )
                    .toList(),
              ),
            ],
          );
        },
      ),
    );

    final output = await getTemporaryDirectory();
    final file = File(
      "${output.path}/service_record_${vehicle.plateNumber}.pdf",
    );
    await file.writeAsBytes(await pdf.save());
    await Share.shareXFiles([XFile(file.path)], text: 'Laporan Service Record');
  }

  Future<void> _exportExcel(BuildContext context, WidgetRef ref) async {
    final vehicle = ref.read(currentVehicleProvider);
    if (vehicle == null) return;

    final logs = await ref.read(maintenanceLogsProvider(vehicle.id).future);

    var excel = Excel.createExcel();
    Sheet sheetObject = excel['Service_Record'];

    sheetObject.appendRow([
      TextCellValue('Tanggal'),
      TextCellValue('Bengkel'),
      TextCellValue('Oli'),
      TextCellValue('Biaya'),
      TextCellValue('Odometer'),
    ]);

    for (var log in logs) {
      sheetObject.appendRow([
        TextCellValue(log.date.toString().substring(0, 10)),
        TextCellValue(log.workshopName),
        TextCellValue(log.oilBrand),
        IntCellValue(log.cost.toInt()),
        IntCellValue(log.odometer),
      ]);
    }

    final bytes = excel.encode();
    if (bytes != null) {
      final output = await getTemporaryDirectory();
      final file = File(
        "${output.path}/laporan_biaya_${vehicle.plateNumber}.xlsx",
      );
      await file.writeAsBytes(bytes);
      await Share.shareXFiles([
        XFile(file.path),
      ], text: 'Laporan Biaya Service');
    }
  }
}
