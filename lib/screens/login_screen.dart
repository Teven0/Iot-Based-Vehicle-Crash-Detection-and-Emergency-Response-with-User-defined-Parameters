import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'signup_screen.dart';
import 'dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _errorMessage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  MediaQuery.of(context).size.height -
                  MediaQuery.of(context).padding.top -
                  MediaQuery.of(context).padding.bottom,
            ),
            child: IntrinsicHeight(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Spacer(),
                  Center(
                    child: Column(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: AppTheme.r16,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.08),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(10),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.asset(
                              'assets/CD.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text("Crash Detection", style: AppTheme.display(26)),
                        const SizedBox(height: 6),
                        Text(
                          "Sign in to your account",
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Email",
                          style: AppTheme.label(13, color: AppTheme.textSecond),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: emailController,
                          keyboardType: TextInputType.emailAddress,
                          style: AppTheme.label(14),
                          onChanged: (_) =>
                              setState(() => _errorMessage = null),
                          decoration: InputDecoration(
                            hintText: "you@example.com",
                            hintStyle: AppTheme.body(
                              14,
                              color: AppTheme.textMuted,
                            ),
                            prefixIcon: Icon(
                              Icons.mail_outline,
                              size: 18,
                              color: AppTheme.textMuted,
                            ),
                            filled: true,
                            fillColor: AppTheme.surfaceAlt,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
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
                              borderSide: BorderSide(
                                color: AppTheme.primary,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "Password",
                          style: AppTheme.label(13, color: AppTheme.textSecond),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: passwordController,
                          obscureText: _obscure,
                          style: AppTheme.label(14),
                          onChanged: (_) =>
                              setState(() => _errorMessage = null),
                          decoration: InputDecoration(
                            hintText: "••••••••",
                            hintStyle: AppTheme.body(
                              14,
                              color: AppTheme.textMuted,
                            ),
                            prefixIcon: Icon(
                              Icons.lock_outline,
                              size: 18,
                              color: _errorMessage != null
                                  ? Colors.red.shade400
                                  : AppTheme.textMuted,
                            ),
                            suffixIcon: GestureDetector(
                              onTap: () => setState(() => _obscure = !_obscure),
                              child: Icon(
                                _obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 18,
                                color: AppTheme.textMuted,
                              ),
                            ),
                            filled: true,
                            fillColor: _errorMessage != null
                                ? Colors.red.shade50
                                : AppTheme.surfaceAlt,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: AppTheme.r12,
                              borderSide: BorderSide(color: AppTheme.border),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: AppTheme.r12,
                              borderSide: BorderSide(
                                color: _errorMessage != null
                                    ? Colors.red.shade300
                                    : AppTheme.border,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: AppTheme.r12,
                              borderSide: BorderSide(
                                color: _errorMessage != null
                                    ? Colors.red.shade400
                                    : AppTheme.primary,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                        if (_errorMessage != null) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                Icons.error_outline,
                                size: 14,
                                color: Colors.red.shade400,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: AppTheme.body(
                                    13,
                                    color: Colors.red.shade400,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 24),
                        GestureDetector(
                          onTap: _loading ? null : _handleLogin,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: double.infinity,
                            height: 52,
                            decoration: BoxDecoration(
                              color: _loading
                                  ? AppTheme.surfaceAlt
                                  : AppTheme.primary,
                              borderRadius: AppTheme.r12,
                              boxShadow: _loading
                                  ? null
                                  : [
                                      BoxShadow(
                                        color: AppTheme.primary.withOpacity(
                                          0.25,
                                        ),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                            ),
                            child: Center(
                              child: _loading
                                  ? SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppTheme.textMuted,
                                      ),
                                    )
                                  : Text(
                                      "Sign In",
                                      style: AppTheme.label(
                                        15,
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const SignupScreen(),
                          ),
                        );
                      },
                      child: RichText(
                        text: TextSpan(
                          text: "Don't have an account? ",
                          style: AppTheme.body(14, color: AppTheme.textMuted),
                          children: [
                            TextSpan(
                              text: "Sign Up",
                              style: AppTheme.label(
                                14,
                                color: AppTheme.primary,
                              ),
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

  Future<void> _handleLogin() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      setState(() => _errorMessage = "Email and password are required.");
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final user = await AuthService().login(email, password);
      if (user != null && mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const DashboardScreen()),
        );
      }
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      setState(() {
        if (msg.contains('wrong-password') ||
            msg.contains('invalid-credential')) {
          _errorMessage = "Incorrect password. Please try again.";
        } else if (msg.contains('user-not-found')) {
          _errorMessage = "No account found with this email.";
        } else if (msg.contains('invalid-email')) {
          _errorMessage = "Please enter a valid email address.";
        } else if (msg.contains('too-many-requests')) {
          _errorMessage = "Too many attempts. Please try again later.";
        } else {
          _errorMessage = "Login failed. Please try again.";
        }
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}