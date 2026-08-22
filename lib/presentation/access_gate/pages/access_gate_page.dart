import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wiz_player/dashboard/services/admin_service.dart';
import 'package:wiz_player/analytics/services/access_code_service.dart';
import 'package:wiz_player/core/config/theme/app_colors.dart';
import 'package:wiz_player/dashboard/dashboard_shell.dart';
import 'package:wiz_player/presentation/homepage/pages/base_page.dart';

/// Full-screen invite-code entry page shown to first-time users.
class AccessGatePage extends StatefulWidget {
  const AccessGatePage({super.key});

  @override
  State<AccessGatePage> createState() => _AccessGatePageState();
}

class _AccessGatePageState extends State<AccessGatePage>
    with TickerProviderStateMixin {
  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _focus = FocusNode();

  bool _isLoading = false;
  String? _errorMessage;

  late final AnimationController _shakeCtrl;
  late final AnimationController _pulseCtrl;
  late final Animation<double> _shakeAnim;
  late final Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _pulseCtrl = AnimationController(
      duration: const Duration(milliseconds: 1800),
      vsync: this,
    )..repeat(reverse: true);

    _shakeAnim = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -10.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -10.0, end: 10.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 10.0, end: -6.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -6.0, end: 6.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 6.0, end: 0.0), weight: 1),
    ]).animate(_shakeCtrl);

    _pulseAnim = Tween(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    _shakeCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _ctrl.text.trim();
    if (code.isEmpty) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await AccessCodeService.instance.redeemCode(code);

    if (!mounted) return;

    if (result.isSuccess) {
      // Navigate to main app
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, _, _) => const HomePage(),
          transitionsBuilder: (_, anim, _, child) =>
              FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    } else {
      _shakeCtrl.forward(from: 0);
      setState(() {
        _isLoading = false;
        _errorMessage = result.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildLogo(),
                const SizedBox(height: 48),
                _buildHeading(),
                const SizedBox(height: 8),
                _buildSubtitle(),
                const SizedBox(height: 40),
                _buildInputField(),
                const SizedBox(height: 12),
                _buildErrorMessage(),
                const SizedBox(height: 24),
                _buildSubmitButton(),
                const SizedBox(height: 32),
                _buildHint(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return AnimatedBuilder(
      animation: _pulseAnim,
      builder: (_, _) => Transform.scale(
        scale: _pulseAnim.value,
        child: Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(
              colors: [AppColors.primary, Color(0xff0a8a7e)],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.4),
                blurRadius: 30,
                spreadRadius: 4,
              ),
            ],
          ),
          child: const Icon(
            Icons.music_note_rounded,
            color: Colors.white,
            size: 52,
          ),
        ),
      ),
    );
  }

  Widget _buildHeading() {
    return const Text(
      'WizPlayer',
      style: TextStyle(
        color: Colors.white,
        fontSize: 36,
        fontWeight: FontWeight.w900,
        fontFamily: 'Bitter',
        letterSpacing: 1.5,
      ),
    );
  }

  Widget _buildSubtitle() {
    return Text(
      'Enter your access code to unlock',
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.55),
        fontSize: 15,
        fontFamily: 'Bitter',
      ),
    );
  }

  Widget _buildInputField() {
    return AnimatedBuilder(
      animation: _shakeAnim,
      builder: (_, child) => Transform.translate(
        offset: Offset(_shakeAnim.value, 0),
        child: child,
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              AppColors.primary.withValues(alpha: 0.15),
              AppColors.primary.withValues(alpha: 0.05),
            ],
          ),
          border: Border.all(
            color: _errorMessage != null
                ? AppColors.pink.withValues(alpha: 0.6)
                : AppColors.primary.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: TextField(
          controller: _ctrl,
          focusNode: _focus,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontFamily: 'Bitter',
            fontWeight: FontWeight.w600,
            letterSpacing: 8,
          ),
          textAlign: TextAlign.center,
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [
            TextInputFormatter.withFunction(
              (oldValue, newValue) => newValue.copyWith(
                text: newValue.text.toUpperCase(),
              ),
            ),
          ],
          maxLength: 12,
          decoration: InputDecoration(
            hintText: 'XXXXXXXX',
            hintStyle: TextStyle(
              color: Colors.white.withValues(alpha: 0.2),
              letterSpacing: 6,
              fontSize: 20,
            ),
            counterText: '',
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 20,
            ),
          ),
          onSubmitted: (_) => _submit(),
          enabled: !_isLoading,
        ),
      ),
    );
  }

  Widget _buildErrorMessage() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: _errorMessage != null
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: AppColors.pink, size: 16),
                const SizedBox(width: 6),
                Text(
                  _errorMessage!,
                  key: ValueKey(_errorMessage),
                  style: const TextStyle(
                    color: AppColors.pink,
                    fontSize: 13,
                    fontFamily: 'Bitter',
                  ),
                ),
              ],
            )
          : const SizedBox.shrink(),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: _isLoading
                ? [Colors.grey.shade700, Colors.grey.shade800]
                : [AppColors.primary, const Color(0xff0ea596)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: _isLoading
              ? []
              : [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: _isLoading ? null : _submit,
            child: Center(
              child: _isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : const Text(
                      'Unlock App',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Bitter',
                        letterSpacing: 1,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  void _showAdminLoginDialog(BuildContext context) {
    final controller = TextEditingController();
    bool hasError = false;
    bool isChecking = false;

    showDialog(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: isDark ? const Color(0xff121212) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Admin Access',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: controller,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black),
                    decoration: InputDecoration(
                      hintText: 'Enter Admin PIN',
                      errorText: hasError ? 'Incorrect PIN' : null,
                      focusedBorder: const UnderlineInputBorder(
                        borderSide: BorderSide(color: AppColors.primary),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isChecking ? null : () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: isChecking
                      ? null
                      : () async {
                          setState(() {
                            isChecking = true;
                            hasError = false;
                          });
                          final pin = controller.text.trim();
                          final isValid = await AdminService.instance.verifyAdminPin(pin);
                          if (!context.mounted) return;
                          
                          if (isValid) {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const DashboardShell(),
                              ),
                            );
                          } else {
                            setState(() {
                              hasError = true;
                              isChecking = false;
                            });
                          }
                        },
                  child: isChecking 
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) 
                      : const Text('Login'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildHint() {
    return Column(
      children: [
        Text(
          'Don\'t have a code? Contact the app admin.',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.3),
            fontSize: 12,
            fontFamily: 'Bitter',
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: () => _showAdminLoginDialog(context),
          child: Text(
            'Admin Login',
            style: TextStyle(
              color: AppColors.primary.withValues(alpha: 0.8),
              fontFamily: 'Bitter',
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
