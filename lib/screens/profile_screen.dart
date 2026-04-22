import 'package:flutter/material.dart';
import '../main.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: const Text('Profile',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: AppColors.creamDark,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.construction_rounded,
                  size: 56, color: AppColors.amber.withValues(alpha: 0.7)),
            ),
            const SizedBox(height: 24),
            const Text('Coming Soon',
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy)),
            const SizedBox(height: 8),
            Text(
              'Profile settings, shop info, and more\nwill be available in a future update.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: AppColors.textMuted, fontSize: 14, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
