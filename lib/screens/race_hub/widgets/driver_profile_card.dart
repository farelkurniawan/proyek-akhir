import 'package:flutter/material.dart';
import '../../../../config/app_config.dart';

// [UI]: Komponen kartu profil pembalap McLaren (Lando Norris / Oscar Piastri)
class DriverProfileCard extends StatelessWidget {
  final String name;
  final String number;
  final String country;
  final int points;
  final String imageAsset;
  final int position;

  const DriverProfileCard({
    super.key,
    required this.name,
    required this.number,
    required this.country,
    required this.points,
    required this.imageAsset,
    required this.position,
  });

  @override
  Widget build(BuildContext context) {
    // [UI]: Container kartu driver horizontal dengan border radius dan bayangan
    return Container(
      width: 260,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppConfig.pureWhite,
        borderRadius: BorderRadius.circular(AppConfig.radiusLarge), // <-- Radius sudut kartu driver
        border: Border.all(color: AppConfig.borderGrey),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // [UI]: Foto portrait pembalap dalam lingkaran ClipOval
          ClipOval(
            child: Container(
              width: 60,
              height: 60,
              color: AppConfig.lightGrey,
              child: Image.asset(
                imageAsset,
                fit: BoxFit.cover,
                alignment: const Alignment(0, -0.7),
                errorBuilder: (_, _, _) => Icon(
                  Icons.person,
                  size: 32,
                  color: AppConfig.greyText.withValues(alpha: 0.5),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // [UI]: Nama pembalap dan peringkat klasemen sementara F1
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: AppConfig.blackText,
                    fontSize: 14,
                    fontWeight: AppConfig.weightBold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  'Posisi: $position',
                  style: const TextStyle(
                    color: AppConfig.greyText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          // [UI]: Angka total poin pembalap dalam font tebal Papaya Orange
          Text(
            '$points Pts',
            style: const TextStyle(
              color: AppConfig.papayaOrange, // <-- Warna teks angka poin
              fontSize: 16, // <-- Ukuran font teks poin balapan
              fontWeight: AppConfig.weightBlack,
            ),
          ),
        ],
      ),
    );
  }
}
