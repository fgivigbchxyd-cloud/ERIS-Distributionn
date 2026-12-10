import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import 'app_shell.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const _LoadingSplash();
        }
        if (provider.initializationError != null) {
          return _InitializationFailure(
            message: provider.initializationError!,
            onRetry: provider.initialize,
          );
        }
        return const AppShell();
      },
    );
  }
}

class _LoadingSplash extends StatelessWidget {
  const _LoadingSplash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ErisLogo(size: 144),
            SizedBox(height: 24),
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('جاري تجهيز التوزيعات'),
          ],
        ),
      ),
    );
  }
}

class _InitializationFailure extends StatelessWidget {
  const _InitializationFailure({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _ErisLogo(size: 120),
              const SizedBox(height: 20),
              const Text(
                'تعذر فتح قاعدة البيانات',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErisLogo extends StatelessWidget {
  const _ErisLogo({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/eris_logo.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
      );
}
