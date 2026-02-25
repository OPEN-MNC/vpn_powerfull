import 'dart:async';
import 'dart:io';

/// Configuration for a Windows SSTP VPN Connection
class VpnServerConfig {
  final String hostName;
  final String username;
  final String password;
  final String profileName;

  const VpnServerConfig({
    required this.hostName,
    required this.username,
    required this.password,
    this.profileName = "WindowsSstpVPN",
  });
}

/// The core native Windows MS-SSTP connection engine
class WindowsSstpEngine {
  /// Test if the server's TCP port 443 (SSTP) is open, avoiding long timeout hangs
  static Future<bool> pingSstpPort(String hostName, {Duration timeout = const Duration(seconds: 2)}) async {
    try {
      final socket = await Socket.connect(hostName, 443, timeout: timeout);
      socket.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Connect to the Windows VPN using native OS commands
  static Future<bool> connect(VpnServerConfig config) async {
    if (!Platform.isWindows) {
      throw UnsupportedError("WindowsSstpEngine is only supported on Windows.");
    }
    
    try {
      // 1. Clean up any existing VPN profiles with that name
      await disconnect(profileName: config.profileName);

      // 2. Add the dynamic MS-SSTP VPN Connection natively to Windows
      final addResult = await Process.run('powershell', [
        '-Command',
        'Add-VpnConnection -Name "${config.profileName}" -ServerAddress "${config.hostName}" -TunnelType SSTP -AuthenticationMethod Pap,Chap,MsChapv2 -EncryptionLevel Optional -Force'
      ]);

      if (addResult.exitCode != 0) return false;

      // 3. Dial the connection
      final dialResult = await Process.run('rasdial', [
        config.profileName,
        config.username,
        config.password
      ]);

      return dialResult.exitCode == 0;
    } catch (e) {
      return false;
    }
  }

  /// Disconnects from the VPN profile and deletes it from Windows settings
  static Future<void> disconnect({String profileName = "WindowsSstpVPN"}) async {
    if (!Platform.isWindows) return;
    
    try {
      await Process.run('rasdial', [
        profileName,
        '/DISCONNECT'
      ]);

      await Process.run('powershell', [
        '-Command',
        'Remove-VpnConnection -Name "$profileName" -Force -PassThru'
      ]);
    } catch (_) {}
  }
}
