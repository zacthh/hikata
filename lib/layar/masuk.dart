import 'package:flutter/material.dart';
import 'package:ppkd_b6/gen/strings.g.dart';
import 'package:ppkd_b6/provider/provider_autentikasi.dart';
import 'package:ppkd_b6/provider/provider_misi.dart';
import 'package:ppkd_b6/provider/provider_profil.dart';
import 'package:ppkd_b6/layar/reset_sandi.dart';
import 'package:ppkd_b6/layar/tata_utama.dart';
import 'package:ppkd_b6/tema/tema_aplikasi.dart';
import 'package:ppkd_b6/widget/umum/tombol_gradient.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'daftar.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;
  bool _isLoading = false;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;
  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 800),
    );
    _fadeAnim = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _slideAnim = Tween<Offset>(
      begin: Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> login() async {


    if (formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      final String email = emailController.text.trim();
      final String password = passwordController.text;

      final authProvider = context.read<AuthProvider>();
      final bool success = await authProvider.login(email, password);

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              authProvider.errorMessage.isNotEmpty
                  ? authProvider.errorMessage
                  : Translations.of(context).auth.messages.loginFailed,
              style: TextStyle(fontFamily: 'Poppins'),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        authProvider.clearError();
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('has_completed_onboarding', true);

        if (!mounted) return;
        await context.read<ProfileProvider>().refresh();
        if (!mounted) return;
        context.read<MissionProvider>().loadMissions();

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const TataUtama()),
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(gradient: context.hiKata.backgroundGradient),
        child: Stack(
          children: [
            Positioned(
              top: -40,
              right: -40,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.04),
                ),
              ),
            ),
            Positioned(
              bottom: -40,
              left: -40,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.04),
                ),
              ),
            ),
            Positioned(
              top: 50,
              right: 20,
              child: Text(
                'あ',
                style: TextStyle(
                  fontSize: 70,
                  color: Colors.white.withValues(alpha: 0.04),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: CustomScrollView(
                  slivers: [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Column(
                        children: [
                          Spacer(flex: 2),
                          FadeTransition(
                            opacity: _fadeAnim,
                            child: Column(
                              children: [
                                SizedBox(
                                  width: 100,
                                  height: 100,
                                  child: Padding(
                                    padding: EdgeInsets.all(10),
                                    child: Image.asset(
                                      'assets/images/LogoHikata2.png',
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                                SizedBox(height: 20),
                                Text(
                                  context.t.auth.loginTitle,
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.appTitle.copyWith(
                                    fontSize: 26,
                                    letterSpacing: 1.5,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Spacer(flex: 3),
                          SlideTransition(
                            position: _slideAnim,
                            child: FadeTransition(
                              opacity: _fadeAnim,
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 22,
                                ),
                                decoration: AppDecorations.cardDecorationOf(context),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 4,
                                          height: 22,
                                          decoration: BoxDecoration(
                                            gradient: AppColors.buttonGradient,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                        ),
                                        SizedBox(width: 10),
                                        Text(
                                          t.auth.login,
                                          style: AppTextStyles.cardTitle.copyWith(
                                            fontSize: 22,
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 16),
                                    Form(
                                      key: formKey,
                                      child: Column(
                                        children: [
                                          TextFormField(
                                            controller: emailController,
                                            keyboardType: TextInputType.emailAddress,
                                            style: TextStyle(
                                              fontFamily: 'Poppins',
                                              fontSize: 14,
                                              color: context.hiKata.textPrimary,
                                            ),
                                            decoration: AppDecorations.fieldDecoration(
                                              context,
                                              hint: t.auth.emailHint,
                                              icon: Icons.email_outlined,
                                            ),
                                            validator: (value) {
                                              if (value == null || value.isEmpty) {
                                                return t.auth.validation.emailEmpty;
                                              }
                                              if (!value.contains('@')) {
                                                return t.auth.validation.emailInvalid;
                                              }
                                              return null;
                                            },
                                          ),
                                          SizedBox(height: 12),
                                          TextFormField(
                                            controller: passwordController,
                                            obscureText: _obscurePassword,
                                            style: TextStyle(
                                              fontFamily: 'Poppins',
                                              fontSize: 14,
                                              color: context.hiKata.textPrimary,
                                            ),
                                            decoration: AppDecorations.fieldDecoration(
                                              context,
                                              hint: t.auth.passwordHint,
                                              icon: Icons.lock_outline,
                                              suffix: IconButton(
                                                padding: EdgeInsets.zero,
                                                constraints: BoxConstraints(),
                                                icon: Icon(
                                                  _obscurePassword
                                                      ? Icons.visibility_off_outlined
                                                      : Icons.visibility_outlined,
                                                  color: context.hiKata.textMuted,
                                                  size: 20,
                                                ),
                                                onPressed: () {
                                                  setState(() {
                                                    _obscurePassword =
                                                        !_obscurePassword;
                                                  });
                                                },
                                              ),
                                            ),
                                            validator: (value) {
                                              if (value == null || value.isEmpty) {
                                                return t
                                                    .auth
                                                    .validation
                                                    .passwordEmpty;
                                              }
                                              if (value.length < 6) {
                                                return t
                                                    .auth
                                                    .validation
                                                    .passwordTooShort;
                                              }
                                              return null;
                                            },
                                          ),
                                          Align(
                                            alignment: Alignment.centerRight,
                                            child: GestureDetector(
                                              onTap: () {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (_) => ResetPassword(),
                                                  ),
                                                );
                                              },
                                              child: Padding(
                                                padding: EdgeInsets.only(
                                                  top: 8,
                                                  bottom: 12,
                                                ),
                                                child: Text(
                                                  t.auth.forgotPassword,
                                                  style: AppTextStyles.linkText,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 24),
                                          TombolGradient(
                                            label: t.auth.login.toUpperCase(),
                                            onPressed: login,
                                            isLoading: _isLoading,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Spacer(flex: 3),
                          FadeTransition(
                            opacity: _fadeAnim,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  t.auth.dontHaveAccount,
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 14,
                                    color: Colors.white70,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => RegisterScreen(),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    t.auth.register,
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.accentLight,
                                      decoration: TextDecoration.underline,
                                      decorationColor: AppColors.accentLight,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Spacer(flex: 1),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}



