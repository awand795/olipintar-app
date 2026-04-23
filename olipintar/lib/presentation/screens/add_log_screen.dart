import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../../data/models/maintenance_log_model.dart';
import '../../data/models/vehicle_model.dart';
import '../providers/app_providers.dart';

class AddLogScreen extends ConsumerStatefulWidget {
  final Vehicle vehicle;
  const AddLogScreen({super.key, required this.vehicle});

  @override
  ConsumerState<AddLogScreen> createState() => _AddLogScreenState();
}

class _AddLogScreenState extends ConsumerState<AddLogScreen> {
  final _picker = ImagePicker();
  final _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
  File? _image;
  bool _isProcessing = false;
  bool _isManualMode = true;
  
  final _rawTextController = TextEditingController();
  final _workshopController = TextEditingController();
  final _oilController = TextEditingController();
  final _volumeController = TextEditingController();
  final _costController = TextEditingController();
  final _odometerController = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  @override
  void dispose() {
    _textRecognizer.close();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final pickedFile = await _picker.pickImage(source: source);
    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
        _isProcessing = true;
        _isManualMode = false;
      });
      _performLocalOCR();
    }
  }

  Future<void> _performLocalOCR() async {
    if (_image == null) return;
    try {
      final inputImage = InputImage.fromFilePath(_image!.path);
      final recognizedText = await _textRecognizer.processImage(inputImage);
      setState(() => _rawTextController.text = recognizedText.text);
      _analyzeWithAI();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal OCR: $e')));
      }
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _analyzeWithAI() async {
    if (_rawTextController.text.isEmpty) return;
    setState(() => _isProcessing = true);
    try {
      final data = await ref.read(aiServiceProvider).extractDataFromRawText(_rawTextController.text);
      setState(() {
        _workshopController.text = data['Nama Bengkel'] ?? '';
        _oilController.text = data['Merk Oli'] ?? data['Jenis/Merk Oli yang dibeli'] ?? '';
        _volumeController.text = (data['Volume (L)'] ?? data['Volume oli (liter)'] ?? '').toString();
        _costController.text = (data['Total biaya'] ?? '').toString();
        _odometerController.text = (data['Odometer'] ?? data['Odometer saat ini'] ?? '').toString();
        if (data['Tanggal transaksi'] != null) {
          try { _selectedDate = DateTime.parse(data['Tanggal transaksi']); } catch (_) {}
        }
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('AI sedang sibuk, silakan isi manual.')));
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _save() async {
    if (_workshopController.text.isEmpty || _oilController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mohon lengkapi data bengkel dan oli.')));
      return;
    }

    setState(() => _isProcessing = true);
    try {
      final log = MaintenanceLog(
        id: '',
        vehicleId: widget.vehicle.id,
        date: _selectedDate,
        workshopName: _workshopController.text,
        oilBrand: _oilController.text,
        volume: double.tryParse(_volumeController.text) ?? 0,
        cost: double.tryParse(_costController.text) ?? 0,
        odometer: int.tryParse(_odometerController.text) ?? 0,
      );

      final savedLog = await ref.read(maintenanceServiceProvider).addLog(log);
      
      final analysis = await ref.read(aiServiceProvider).analyzeOilHealth(
        vehicleInfo: '${widget.vehicle.brand} ${widget.vehicle.model}',
        lastChangeDate: DateFormat('yyyy-MM-dd').format(_selectedDate),
        lastOdometer: log.odometer,
        oilType: log.oilBrand,
        currentDate: DateFormat('yyyy-MM-dd').format(DateTime.now()),
        currentOdometer: log.odometer,
        nextServiceOdometer: log.odometer + 5000,
      );

      // Simpan analisis ke DB
      await ref.read(maintenanceServiceProvider).updateLogAnalysis(savedLog.id, analysis);

      if (mounted) {
        _showAnalysisDialog(analysis);
      }
    } catch (e) {
       if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  void _showAnalysisDialog(String analysis) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: Colors.blue),
            SizedBox(width: 10),
            Text('Analisis AI'),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: MarkdownBody(
              data: analysis,
              styleSheet: MarkdownStyleSheet(
                p: const TextStyle(
                    color: Color(0xFF1E293B), height: 1.5, fontSize: 14),
                strong: const TextStyle(
                    fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                listBullet: const TextStyle(color: Colors.blue),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () {
                Navigator.pop(context);
                ref.invalidate(userVehiclesProvider);
                Navigator.pop(context);
              },
              child: const Text('Tutup')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Tambah Riwayat', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          TextButton.icon(
            onPressed: () => setState(() => _isManualMode = !_isManualMode),
            icon: Icon(_isManualMode ? Icons.camera_alt_outlined : Icons.edit_note),
            label: Text(_isManualMode ? 'Scan Struk' : 'Mode Manual'),
          )
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!_isManualMode) ...[
                  _buildImagePicker(),
                  const SizedBox(height: 24),
                ],
                _buildFormSection(),
                const SizedBox(height: 100),
              ],
            ),
          ),
          if (_isProcessing) 
            Container(
              color: Colors.black12,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
      bottomSheet: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
        ),
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _isProcessing ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F172A),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Simpan & Analisis', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
      ),
    );
  }

  Widget _buildImagePicker() {
    return GestureDetector(
      onTap: () => _showPickerOptions(),
      child: Container(
        height: 180,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.blue.withOpacity(0.2), width: 2),
        ),
        child: _image != null
            ? ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.file(_image!, fit: BoxFit.cover))
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_a_photo_rounded, size: 48, color: Colors.blue),
                  const SizedBox(height: 12),
                  Text('Ambil Foto Struk', style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.bold)),
                  const Text('AI akan mengisi form secara otomatis', style: TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
      ),
    );
  }

  Widget _buildFormSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Detail Perawatan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        _buildTextField('Nama Bengkel', _workshopController, Icons.store_rounded),
        const SizedBox(height: 16),
        _buildTextField('Merk/Tipe Oli', _oilController, Icons.oil_barrel_rounded),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _buildTextField('Volume (L)', _volumeController, Icons.water_drop_rounded, isNumber: true)),
            const SizedBox(width: 16),
            Expanded(child: _buildTextField('Total Biaya', _costController, Icons.payments_rounded, isNumber: true)),
          ],
        ),
        const SizedBox(height: 16),
        _buildTextField('Odometer Saat Ini (KM)', _odometerController, Icons.speed_rounded, isNumber: true),
        const SizedBox(height: 16),
        InkWell(
          onTap: () async {
            final date = await showDatePicker(context: context, initialDate: _selectedDate, firstDate: DateTime(2000), lastDate: DateTime.now());
            if (date != null) setState(() => _selectedDate = date);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_month_rounded, color: Colors.grey, size: 20),
                const SizedBox(width: 12),
                Text(DateFormat('dd MMMM yyyy').format(_selectedDate), style: const TextStyle(fontSize: 16)),
                const Spacer(),
                const Text('Ubah', style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, IconData icon, {bool isNumber = false}) {
    return TextField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
      ),
    );
  }

  void _showPickerOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(leading: const Icon(Icons.camera_alt), title: const Text('Kamera'), onTap: () { Navigator.pop(context); _pickImage(ImageSource.camera); }),
            ListTile(leading: const Icon(Icons.photo_library), title: const Text('Galeri'), onTap: () { Navigator.pop(context); _pickImage(ImageSource.gallery); }),
          ],
        ),
      ),
    );
  }
}
