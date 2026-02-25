import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/vpn_provider.dart';
import '../theme/app_theme.dart';

class ServersScreen extends StatefulWidget {
  const ServersScreen({super.key});

  @override
  State<ServersScreen> createState() => _ServersScreenState();
}

class _ServersScreenState extends State<ServersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.read<VpnProvider>().availableServers.isEmpty) {
        context.read<VpnProvider>().fetchServers();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Location'),
      ),
      body: Consumer<VpnProvider>(
        builder: (context, vpn, child) {
          if (vpn.isLoadingServers) {
            return const Center(child: CircularProgressIndicator(color: AppTheme.accentColor));
          }

          if (vpn.availableServers.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: AppTheme.errorColor),
                  const SizedBox(height: 16),
                  const Text('No servers found. Please try again later.'),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: vpn.fetchServers,
                    child: const Text('Retry'),
                  )
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: vpn.availableServers.length,
            padding: const EdgeInsets.all(16),
            itemBuilder: (context, index) {
              final server = vpn.availableServers[index];
              final isSelected = vpn.selectedServer?.ip == server.ip;

              return Card(
                color: isSelected ? AppTheme.accentColor.withValues(alpha: 0.1) : AppTheme.cardColor,
                elevation: 4,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: isSelected ? AppTheme.accentColor : Colors.transparent,
                    width: isSelected ? 2 : 0,
                  ),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                    child: Text(
                      server.countryShort,
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.accentColor),
                    ),
                  ),
                  title: Text(server.countryLong, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Ping: ${server.ping} ms  •  Speed: ${server.speedInMbps}'),
                  trailing: Icon(
                    isSelected ? Icons.check_circle : Icons.chevron_right,
                    color: isSelected ? AppTheme.accentColor : AppTheme.textSecondaryColor,
                  ),
                  onTap: () {
                    vpn.selectServer(server);
                    Navigator.pop(context);
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
