import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../screens/vehicle_selection_screen.dart';
import '../theme/app_theme.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emergencyController = TextEditingController();

  bool loading = false;
  bool _obscure = true;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    nameController.dispose();
    emergencyController.dispose();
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
                          child: const Icon(Icons.shield_outlined,
                              size: 32, color: Colors.white),
                        ),
                        const SizedBox(height: 16),
                        Text("Create Account", style: AppTheme.display(26)),
                        const SizedBox(height: 6),
                        Text(
                          "Fill in your details to get started",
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
                              Text("Full name",
                                  style: AppTheme.label(13,
                                      color: AppTheme.textSecond)),
                              const SizedBox(height: 6),
                              _buildField(
                                controller: nameController,
                                hint: "Your full name",
                                icon: Icons.person_outline,
                                keyboardType: TextInputType.name,
                              ),
                              const SizedBox(height: 16),
                              Text("Emergency contact number",
                                  style: AppTheme.label(13,
                                      color: AppTheme.textSecond)),
                              const SizedBox(height: 6),
                              _buildField(
                                controller: emergencyController,
                                hint: "+63 912 345 6789",
                                icon: Icons.phone_outlined,
                                keyboardType: TextInputType.phone,
                              ),
                              const SizedBox(height: 16),
                              Divider(color: AppTheme.border, height: 1),
                              const SizedBox(height: 16),
                              Text("Email",
                                  style: AppTheme.label(13,
                                      color: AppTheme.textSecond)),
                              const SizedBox(height: 6),
                              _buildField(
                                controller: emailController,
                                hint: "you@example.com",
                                icon: Icons.mail_outline,
                                keyboardType: TextInputType.emailAddress,
                              ),
                              const SizedBox(height: 16),
                              Text("Password",
                                  style: AppTheme.label(13,
                                      color: AppTheme.textSecond)),
                              const SizedBox(height: 6),
                              TextField(
                                controller: passwordController,
                                obscureText: _obscure,
                                style: AppTheme.label(14),
                                decoration: InputDecoration(
                                  hintText: "••••••••",
                                  hintStyle: AppTheme.body(14,
                                      color: AppTheme.textMuted),
                                  prefixIcon: Icon(Icons.lock_outline,
                                      size: 18, color: AppTheme.textMuted),
                                  suffixIcon: GestureDetector(
                                    onTap: () => setState(
                                        () => _obscure = !_obscure),
                                    child: Icon(
                                      _obscure
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      size: 18,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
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
                              const SizedBox(height: 24),
                              GestureDetector(
                                onTap: signUp,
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
                                    child: Text("Create Account",
                                        style: AppTheme.label(15,
                                            color: Colors.white)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: RichText(
                        text: TextSpan(
                          text: "Already have an account? ",
                          style:
                              AppTheme.body(14, color: AppTheme.textMuted),
                          children: [
                            TextSpan(
                              text: "Sign In",
                              style: AppTheme.label(14,
                                  color: AppTheme.primary),
                            ),
                          ],
                        ),
                      ),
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

  Widget _buildField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: AppTheme.label(14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppTheme.body(14, color: AppTheme.textMuted),
        prefixIcon: Icon(icon, size: 18, color: AppTheme.textMuted),
        filled: true,
        fillColor: AppTheme.surfaceAlt,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: AppTheme.r12,
          borderSide: BorderSide(color: AppTheme.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppTheme.r12,
          borderSide: BorderSide(color: AppTheme.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppTheme.r12,
          borderSide: BorderSide(color: AppTheme.primary, width: 1.5),
        ),
      ),
    );
  }

  void signUp() async {
    String email = emailController.text.trim();
    String password = passwordController.text.trim();
    String name = nameController.text.trim();
    String emergency = emergencyController.text.trim();

    if (email.isEmpty ||
        password.isEmpty ||
        name.isEmpty ||
        emergency.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("All fields are required")),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final user = await AuthService().signUp(email, password);
      if (user != null) {
        await FirestoreService().createUser(
          user.uid,
          name,
          email,
          emergency,
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (context) => const VehicleSelectionScreen()),
        );
      }
    } catch (e) {
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Signup failed: $e")),
      );
    }
  }
}