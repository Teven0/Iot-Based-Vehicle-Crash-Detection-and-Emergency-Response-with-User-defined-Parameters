import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import 'dashboard_screen.dart';
import 'dart:math';

class FamilySharingScreen extends StatefulWidget {
  const FamilySharingScreen({super.key});

  @override
  State<FamilySharingScreen> createState() => _FamilySharingScreenState();
}

class _FamilySharingScreenState extends State<FamilySharingScreen> {
  final joinController = TextEditingController();
  bool loading = false;
  String? familyId;

  String generateFamilyId() {
    const letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    const numbers = '0123456789';
    final rand = Random();
    final part1 = String.fromCharCodes(
      List.generate(
          2, (_) => letters.codeUnitAt(rand.nextInt(letters.length))),
    );
    final part2 = String.fromCharCodes(
      List.generate(
          4, (_) => numbers.codeUnitAt(rand.nextInt(numbers.length))),
    );
    return '$part1$part2';
  }

  void createFamily() async {
    setState(() => loading = true);
    final id = generateFamilyId();
    final userId = FirebaseAuth.instance.currentUser!.uid;
    await FirestoreService().createFamily(id, [userId]);
    await FirestoreService().addUserToFamily(userId, id);
    setState(() {
      familyId = id;
      loading = false;
    });
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const DashboardScreen()),
    );
  }

  void joinFamily() async {
    final id = joinController.text.trim();
    if (id.isEmpty) return;
    setState(() => loading = true);
    final userId = FirebaseAuth.instance.currentUser!.uid;
    try {
      await FirestoreService().addUserToFamily(userId, id);
      setState(() {
        familyId = id;
        loading = false;
      });
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const DashboardScreen()),
      );
    } catch (e) {
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to join family: $e")),
      );
    }
  }

  @override
  void dispose() {
    joinController.dispose();
    super.dispose();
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
                          child: const Icon(Icons.group_outlined,
                              size: 32, color: Colors.white),
                        ),
                        const SizedBox(height: 16),
                        Text("Family Sharing", style: AppTheme.display(26)),
                        const SizedBox(height: 6),
                        Text(
                          "Create or join a family group",
                          style: AppTheme.body(14, color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                  if (loading)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: AppTheme.r16,
                        border: Border.all(color: AppTheme.border),
                        boxShadow: AppTheme.cardShadow,
                      ),
                      child: const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 32),
                          child: CircularProgressIndicator(),
                        ),
                      ),
                    )
                  else ...[
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: AppTheme.r16,
                        border: Border.all(color: AppTheme.border),
                        boxShadow: AppTheme.cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppTheme.primarySoft,
                                  borderRadius: AppTheme.r8,
                                  border: Border.all(
                                      color: AppTheme.primaryLight),
                                ),
                                child: Icon(Icons.add_circle_outline,
                                    size: 18, color: AppTheme.primary),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("Create a family",
                                      style: AppTheme.label(15)),
                                  const SizedBox(height: 2),
                                  Text("Generate a new family code",
                                      style: AppTheme.body(12,
                                          color: AppTheme.textMuted)),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          GestureDetector(
                            onTap: createFamily,
                            child: Container(
                              width: double.infinity,
                              height: 52,
                              decoration: BoxDecoration(
                                color: AppTheme.primary,
                                borderRadius: AppTheme.r12,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.primary.withOpacity(0.25),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text("Create Family",
                                    style: AppTheme.label(15,
                                        color: Colors.white)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: Divider(color: AppTheme.border)),
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 12),
                          child: Text("or",
                              style: AppTheme.body(13,
                                  color: AppTheme.textMuted)),
                        ),
                        Expanded(child: Divider(color: AppTheme.border)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: AppTheme.r16,
                        border: Border.all(color: AppTheme.border),
                        boxShadow: AppTheme.cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppTheme.successSoft,
                                  borderRadius: AppTheme.r8,
                                  border: Border.all(
                                      color: AppTheme.successLight),
                                ),
                                child: Icon(Icons.group_add_outlined,
                                    size: 18, color: AppTheme.success),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("Join a family",
                                      style: AppTheme.label(15)),
                                  const SizedBox(height: 2),
                                  Text("Enter an existing family code",
                                      style: AppTheme.body(12,
                                          color: AppTheme.textMuted)),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text("Family code",
                              style: AppTheme.label(13,
                                  color: AppTheme.textSecond)),
                          const SizedBox(height: 6),
                          TextField(
                            controller: joinController,
                            textCapitalization:
                                TextCapitalization.characters,
                            style: AppTheme.label(14),
                            decoration: InputDecoration(
                              hintText: "e.g. AB1234",
                              hintStyle: AppTheme.body(14,
                                  color: AppTheme.textMuted),
                              prefixIcon: Icon(Icons.tag_outlined,
                                  size: 18, color: AppTheme.textMuted),
                              filled: true,
                              fillColor: AppTheme.surfaceAlt,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 14),
                              border: OutlineInputBorder(
                                borderRadius: AppTheme.r12,
                                borderSide:
                                    BorderSide(color: AppTheme.border),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: AppTheme.r12,
                                borderSide:
                                    BorderSide(color: AppTheme.border),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: AppTheme.r12,
                                borderSide: BorderSide(
                                    color: AppTheme.primary, width: 1.5),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          GestureDetector(
                            onTap: joinFamily,
                            child: Container(
                              width: double.infinity,
                              height: 52,
                              decoration: BoxDecoration(
                                color: const Color.fromARGB(241, 191, 114, 114),
                                borderRadius: AppTheme.r12,
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        AppTheme.success.withOpacity(0.25),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text("Join Family",
                                    style: AppTheme.label(15,
                                        color: Colors.white)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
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