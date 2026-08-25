import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_theme.dart';
import 'family_sharing_screen.dart';

class VehicleSelectionScreen extends StatefulWidget {
  const VehicleSelectionScreen({super.key});

  @override
  State<VehicleSelectionScreen> createState() =>
      _VehicleSelectionScreenState();
}

class _VehicleSelectionScreenState extends State<VehicleSelectionScreen> {
  bool isDriver = false;
  String? vehicleType;
  bool loading = false;

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  void saveAndContinue() async {
    final user = _auth.currentUser;
    if (user == null) return;

    if (isDriver && vehicleType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select vehicle type")),
      );
      return;
    }

    setState(() => loading = true);

    await _firestore.collection('users').doc(user.uid).update({
      'isDriver': isDriver,
      'vehicleType': isDriver ? vehicleType : null,
    });

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const FamilySharingScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: MediaQuery.of(context).size.height -
                  MediaQuery.of(context).padding.top -
                  MediaQuery.of(context).padding.bottom,
            ),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Spacer(),
                  Center(
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: AppTheme.primary,
                            borderRadius: AppTheme.r16,
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primary.withOpacity(0.25),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.directions_car_outlined,
                              size: 32, color: Colors.white),
                        ),
                        const SizedBox(height: 16),
                        Text("Vehicle Setup", style: AppTheme.display(26)),
                        const SizedBox(height: 6),
                        Text(
                          "Tell us about your role",
                          style: AppTheme.body(14, color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: AppTheme.r16,
                      border: Border.all(color: AppTheme.border),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: loading
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: CircularProgressIndicator(),
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Do you drive a vehicle?",
                                  style: AppTheme.label(13,
                                      color: AppTheme.textSecond)),
                              const SizedBox(height: 12),
                              GestureDetector(
                                onTap: () => setState(() {
                                  isDriver = !isDriver;
                                  if (!isDriver) vehicleType = null;
                                }),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: isDriver
                                        ? AppTheme.primarySoft
                                        : AppTheme.surfaceAlt,
                                    borderRadius: AppTheme.r12,
                                    border: Border.all(
                                      color: isDriver
                                          ? AppTheme.primaryLight
                                          : AppTheme.border,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        isDriver
                                            ? Icons.directions_car_outlined
                                            : Icons.person_outline,
                                        size: 18,
                                        color: isDriver
                                            ? AppTheme.primary
                                            : AppTheme.textMuted,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              isDriver
                                                  ? "Yes, I drive"
                                                  : "No, I don't drive",
                                              style: AppTheme.label(14,
                                                  color: isDriver
                                                      ? AppTheme.primary
                                                      : AppTheme.textPrimary),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              isDriver
                                                  ? "Crash monitoring will be enabled"
                                                  : "You will receive alerts only",
                                              style: AppTheme.body(12,
                                                  color: AppTheme.textMuted),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Switch(
                                        value: isDriver,
                                        onChanged: (val) => setState(() {
                                          isDriver = val;
                                          if (!val) vehicleType = null;
                                        }),
                                        activeColor: AppTheme.primary,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (isDriver) ...[
                                const SizedBox(height: 20),
                                Divider(color: AppTheme.border, height: 1),
                                const SizedBox(height: 20),
                                Text("Vehicle type",
                                    style: AppTheme.label(13,
                                        color: AppTheme.textSecond)),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _VehicleOption(
                                        label: "Car",
                                        icon: Icons.directions_car_outlined,
                                        selected: vehicleType == 'car',
                                        onTap: () => setState(
                                            () => vehicleType = 'car'),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _VehicleOption(
                                        label: "Motorcycle",
                                        icon: Icons.two_wheeler_outlined,
                                        selected:
                                            vehicleType == 'motorcycle',
                                        onTap: () => setState(() =>
                                            vehicleType = 'motorcycle'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 24),
                              GestureDetector(
                                onTap: saveAndContinue,
                                child: Container(
                                  width: double.infinity,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: AppTheme.primary,
                                    borderRadius: AppTheme.r12,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppTheme.primary
                                            .withOpacity(0.25),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: Text("Continue",
                                        style: AppTheme.label(15,
                                            color: Colors.white)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VehicleOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _VehicleOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primarySoft : AppTheme.surfaceAlt,
          borderRadius: AppTheme.r12,
          border: Border.all(
            color: selected ? AppTheme.primary : AppTheme.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon,
                size: 28,
                color: selected ? AppTheme.primary : AppTheme.textMuted),
            const SizedBox(height: 8),
            Text(label,
                style: AppTheme.label(13,
                    color: selected
                        ? AppTheme.primary
                        : AppTheme.textSecond)),
          ],
        ),
      ),
    );
  }
}