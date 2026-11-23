import 'package:flutter/material.dart';
import '../../../config/app_config.dart';
import '../../../services/ai_prediction_service.dart';

// [UI]: Chip tombol pemicu pop-up kalkulator AI prediksi umur kompon ban
class TirePredictionWidget extends StatelessWidget {
  const TirePredictionWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: const Icon(Icons.psychology, color: AppConfig.papayaOrange, size: 18),
      backgroundColor: AppConfig.lightOrange,
      side: const BorderSide(color: AppConfig.papayaOrange),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConfig.radiusSmall),
      ),
      label: const Text(
        'AI Prediksi Ban',
        style: TextStyle(
          fontSize: 11.5,
          color: AppConfig.blackText,
          fontWeight: AppConfig.weightSemiBold,
        ),
      ),
      onPressed: () {
        showDialog(
          context: context,
          builder: (context) => const _TirePredictionDialog(),
        );
      },
    );
  }
}

class _TirePredictionDialog extends StatefulWidget {
  const _TirePredictionDialog();

  @override
  State<_TirePredictionDialog> createState() => _TirePredictionDialogState();
}

class _TirePredictionDialogState extends State<_TirePredictionDialog> {
  // [FUNGSI]: Service algoritma simulasi prediksi telemetri umur ban
  final AIPredictionService _aiService = AIPredictionService();

  double _currentTemp = 40.0; // <-- Nilai default awal suhu lintasan (°C)
  String _selectedCompound = 'Medium'; // <-- Pilihan jenis ban default awal
  int _predictedLaps = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // [FUNGSI]: Hitung prediksi awal saat dialog pertama kali dibuka
    _calculatePrediction();
  }

  // [FUNGSI]: Kalkulasi estimasi batas lap ban berdasarkan suhu trek dan tipe ban terpilih
  void _calculatePrediction() async {
    setState(() => _isLoading = true);

    final result = await _aiService.predictTireLife(_currentTemp.toInt(), _selectedCompound);

    if (!mounted) return;
    setState(() {
      _predictedLaps = result;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    // [UI]: Dialog modal pop-up AI prediksi ban dengan border radius besar
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConfig.radiusLarge)), // <-- Lengkungan sudut dialog
      backgroundColor: AppConfig.pureWhite,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: AppConfig.lightOrange,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.analytics, color: AppConfig.papayaOrange, size: 20),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI Tire Life Prediction',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppConfig.blackText),
                      ),
                      Text(
                        'Berdasarkan data historis F1',
                        style: TextStyle(color: AppConfig.greyText, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppConfig.greyText),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // [UI]: Baris pemilih jenis kompon ban (Soft, Medium, Hard)
            const Text('Pilih Jenis Ban:', style: TextStyle(fontSize: 13, color: AppConfig.blackText, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: ['Soft', 'Medium', 'Hard'].map((compound) {
                final isSelected = _selectedCompound == compound;
                return ChoiceChip(
                  label: Text(compound),
                  selected: isSelected,
                  selectedColor: AppConfig.papayaOrange,
                  backgroundColor: AppConfig.offWhite,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.black : AppConfig.blackText,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  onSelected: (selected) {
                    if (selected) {
                      setState(() => _selectedCompound = compound);
                      _calculatePrediction();
                    }
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 16),

            // [UI]: Slider pengatur suhu lintasan aspal (20°C - 55°C)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Suhu Lintasan:', style: TextStyle(fontSize: 13, color: AppConfig.blackText)),
                Text(
                  '${_currentTemp.toInt()} °C',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppConfig.papayaOrange, fontSize: 16),
                ),
              ],
            ),
            Slider(
              value: _currentTemp,
              min: 20, // <-- Batas suhu lintasan minimum (°C)
              max: 55, // <-- Batas suhu lintasan maksimum (°C)
              divisions: 7,
              activeColor: AppConfig.papayaOrange, // <-- Warna track aktif slider
              onChanged: (value) => setState(() => _currentTemp = value),
              onChangeEnd: (value) => _calculatePrediction(),
            ),

            const SizedBox(height: 16),

            // [UI]: Banner gelap hasil estimasi total ketahanan lap ban
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
              decoration: BoxDecoration(
                color: AppConfig.anthraciteDark,
                borderRadius: BorderRadius.circular(12),
              ),
              child: _isLoading
                  ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: AppConfig.papayaOrange, strokeWidth: 2)))
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Prediksi Umur Ban ($_selectedCompound):', 
                            style: const TextStyle(color: Colors.white70, fontSize: 13),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),

                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '$_predictedLaps Lap',
                              style: const TextStyle(color: AppConfig.papayaOrange, fontSize: 22, fontWeight: FontWeight.w900), // <-- Ukuran font hasil prediksi lap
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
