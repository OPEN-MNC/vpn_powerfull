import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/vpn_provider.dart';
import 'servers_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    
    // Fetch initial servers list seamlessly
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<VpnProvider>().fetchServers();
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.security, color: AppTheme.accentColor),
            const SizedBox(width: 8),
            Text(
              'Powerfull VPN',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {},
          )
        ],
      ),
      body: Consumer<VpnProvider>(
        builder: (context, vpn, child) {
          final isConnected = vpn.vpnState == VpnState.connected;
          final isConnecting = vpn.vpnState == VpnState.connecting;
          final server = vpn.selectedServer;

          return SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 1),
                
                // Status Text
                Text(
                  isConnected
                      ? 'PROTECTED'
                      : isConnecting
                          ? 'CONNECTING...'
                          : 'UNPROTECTED',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: isConnected ? AppTheme.accentColor : (isConnecting ? Colors.orange : AppTheme.errorColor),
                        letterSpacing: 2,
                      ),
                ),
                
                const Spacer(flex: 2),
                
                // Connection Button
                Center(
                  child: GestureDetector(
                    onTap: () {
                      if (isConnected || isConnecting) {
                        vpn.disconnect();
                      } else {
                        vpn.connect();
                      }
                    },
                    child: AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (context, child) {
                        
                        LinearGradient activeGradient = AppTheme.primaryGradient;
                        Color shadowColor = AppTheme.primaryColor;
                        if (isConnected) {
                          activeGradient = AppTheme.accentGradient;
                          shadowColor = AppTheme.accentColor;
                        } else if (isConnecting) {
                          activeGradient = AppTheme.connectingGradient;
                          shadowColor = Colors.orange;
                        }

                        return Transform.scale(
                          scale: isConnected || isConnecting ? _pulseAnimation.value : 1.0,
                          child: Container(
                            width: 200,
                            height: 200,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: activeGradient,
                              boxShadow: [
                                BoxShadow(
                                  color: shadowColor.withValues(alpha: 0.5),
                                  blurRadius: 40,
                                  spreadRadius: isConnected || isConnecting ? 10 * _pulseAnimation.value : 0,
                                ),
                              ],
                            ),
                            child: Center(
                              child: isConnecting
                                  ? const CircularProgressIndicator(color: Colors.white)
                                  : Icon(
                                      Icons.power_settings_new,
                                      size: 80,
                                      color: Colors.white,
                                    ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                
                const Spacer(flex: 2),

                // Server Selection Card
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ServersScreen()),
                      );
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppTheme.cardColor,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppTheme.backgroundColor,
                            child: Icon(
                              Icons.public,
                              color: server != null ? AppTheme.accentColor : AppTheme.textSecondaryColor,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Location',
                                  style: TextStyle(color: AppTheme.textSecondaryColor, fontSize: 12),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  server?.countryLong ?? 'Select Location',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios, size: 16, color: AppTheme.textSecondaryColor),
                        ],
                      ),
                    ),
                  ),
                ),
                
                const Spacer(flex: 1),
              ],
            ),
          );
        },
      ),
    );
  }
}
