import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../providers/user_provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isQrCodeVisible = false;
  Timer? _timer;
  int _countdownSeconds = 20;
  String? customerId;
  String? qrSvg;
  bool isLoading = false;
  String? error;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      customerId = authProvider.token;

      if (customerId != null) {
        Provider.of<UserProvider>(context, listen: false).fetchUserProfile(customerId!);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    if (customerId != null) {
      await Provider.of<UserProvider>(context, listen: false).fetchUserProfile(customerId!);
    }
  }

  Future<void> fetchQrSvg(String custId) async {
    try {
      setState(() {
        isLoading = true;
        error = null;
        qrSvg = null;
      });
      final api = ApiService();
      final svg = await api.getCustomerQrCode(int.parse(custId));
      setState(() {
        qrSvg = svg;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        error = e.toString();
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final user = userProvider.user;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // App Bar Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Welcome back!',
                          style: TextStyle(
                            fontSize: 14,
                            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                            fontWeight: FontWeight.w500,
                          )),
                      Text(user?.name ?? user?.phone ?? 'Profile',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary,
                          )),
                    ],
                  ),
                  IconButton(
                    icon: Icon(Icons.settings, color: Theme.of(context).colorScheme.primary),
                    onPressed: () => Navigator.pushNamed(context, '/settings'),
                  ),
                ],
              ),
            ),

            // Main content
            Expanded(
              child: userProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : user == null
                      ? Center(child: Text(userProvider.errorMessage ?? 'No user data'))
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              // Points Card with Refresh
                              Stack(
                                children: [
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(24),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Theme.of(context).colorScheme.primary,
                                          Theme.of(context).colorScheme.secondary,
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Column(
                                      children: [
                                        Text('Credits',
                                            style: TextStyle(
                                                fontSize: 16,
                                                color: Colors.white.withOpacity(0.9),
                                                fontWeight: FontWeight.w500)),
                                        const SizedBox(height: 8),
                                        Text(user.points.toString(),
                                            style: const TextStyle(
                                                fontSize: 48,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white)),
                                      ],
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 8,
                                    right: 8,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: IconButton(
                                        icon: _isRefreshing
                                            ? const SizedBox(
                                                width: 20,
                                                height: 20,
                                                child: CircularProgressIndicator(
                                                  color: Colors.white,
                                                  strokeWidth: 2,
                                                ),
                                              )
                                            : const Icon(Icons.refresh,
                                                color: Colors.white, size: 20),
                                        onPressed: () async {
                                          if (!_isRefreshing) {
                                            setState(() {
                                              _isRefreshing = true;
                                            });
                                            await _handleRefresh();
                                            setState(() {
                                              _isRefreshing = false;
                                            });
                                          }
                                        },
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 32),

                              // QR Code Section
                              if (_isQrCodeVisible)
                                Stack(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(24),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).colorScheme.surface,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Column(
                                        children: [
                                          if (isLoading)
                                            const CircularProgressIndicator()
                                          else if (error != null)
                                            Text('Error: $error',
                                                style: const TextStyle(color: Colors.red))
                                          else if (qrSvg != null)
                                            SvgPicture.string(
                                              qrSvg!,
                                              width: 180,
                                              height: 180,
                                            )
                                          else
                                            const Text("No QR available"),
                                          const SizedBox(height: 16),
                                          Text('Scan at Checkout',
                                              style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                  color: Theme.of(context).colorScheme.primary)),
                                          const SizedBox(height: 8),
                                          Text('Show this QR to redeem points',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                  fontSize: 14,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurface
                                                      .withOpacity(0.7))),
                                        ],
                                      ),
                                    ),
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.7),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.timer, color: Colors.white, size: 14),
                                            const SizedBox(width: 4),
                                            Text(
                                              '$_countdownSeconds',
                                              style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 12),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              else
                                SizedBox(
                                  width: double.infinity,
                                  height: 50,
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      if (user != null) {
                                        fetchQrSvg(user.id);
                                        _timer?.cancel();
                                        setState(() {
                                          _isQrCodeVisible = true;
                                          _countdownSeconds = 20;
                                        });
                                        _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
                                          if (!mounted) return;
                                          if (_countdownSeconds > 0) {
                                            setState(() {
                                              _countdownSeconds--;
                                            });
                                          } else {
                                            timer.cancel();
                                            setState(() {
                                              _isQrCodeVisible = false;
                                            });
                                          }
                                        });
                                      }
                                    },
                                    icon: const Icon(Icons.qr_code_scanner),
                                    label: const Text('Generate QR Code'),
                                  ),
                                ),

                              const SizedBox(height: 32),

                              // Statement Button
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: ElevatedButton.icon(
                                  onPressed: () => Navigator.pushNamed(context, '/transactions'),
                                  icon: const Icon(Icons.history),
                                  label: const Text('Statement'),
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
