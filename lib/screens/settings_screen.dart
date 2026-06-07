import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/settings_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _limitController = TextEditingController();
  final SettingsService _settingsService = SettingsService();

  @override
  void initState() {
    super.initState();
    _loadCurrentLimit(); // Mevcut limiti kutucuğa yazdır
  }

  // Kayıtlı limiti yükle
  Future<void> _loadCurrentLimit() async {
    double limit = await _settingsService.getLimit();
    if (limit > 0) {
      _limitController.text = limit.toString();
    }
  }

  // Limiti kaydet ve geri dön
  void _saveSettings() async {
    double? newLimit = double.tryParse(_limitController.text);
    if (newLimit != null) {
      await _settingsService.setLimit(newLimit);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Limit başarıyla güncellendi!')),
        );
        Navigator.pop(
          context,
          true,
        ); // Geri dönerken 'true' gönder ki liste tazelensin
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              "Aylık Harcama Limiti",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _limitController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Örn: 5000',
                suffixText: 'TL',
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              onPressed: _saveSettings,
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
  }
}
