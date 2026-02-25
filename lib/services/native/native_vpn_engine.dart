import 'dart:io';
import 'package:flutter/foundation.dart';
import '../../models/vpn_server.dart';

class NativeVpnEngine {
  static const String _profileName = "PowerfullVPN";

  static Future<bool> connect(VpnServer server) async {
    try {
      debugPrint("Attempting to connect to ${server.hostName} natively via PowerShell MS-SSTP...");
      
      // 0. Fast TCP Pre-check to avoid long Windows rasdial timeouts
      // MS-SSTP uses TCP port 443. If it's closed, the server is blocked/dead.
      try {
        final socket = await Socket.connect(server.hostName, 443, timeout: const Duration(milliseconds: 2500));
        socket.destroy();
        debugPrint("TCP Pre-check successful. Server port 443 is open.");
      } catch (e) {
        debugPrint("TCP Pre-check failed. Server is blocking SSTP traffic, skipping rasdial.");
        return false;
      }

      // 1. Ensure any old profile is cleaned up first
      await disconnect();

      // 2. Add the VPN Profile using PowerShell
      // We strictly use SSTP with Optional Encryption. Using the hostName instead of IP avoids SSL Cert Subject Errors.
      final addResult = await Process.run('powershell', [
        '-Command',
        'Add-VpnConnection -Name "$_profileName" -ServerAddress "${server.hostName}" -TunnelType SSTP -AuthenticationMethod Pap,Chap,MsChapv2 -EncryptionLevel Optional -Force'
      ]);

      if (addResult.exitCode != 0) {
        debugPrint("Failed to create VPN Profile: ${addResult.stderr}");
        return false;
      }

      // 3. Dial the connection using rasdial
      // Syntax: rasdial entryname username password
      final dialResult = await Process.run('rasdial', [
        _profileName,
        'vpn',
        'vpn'
      ]);

      if (dialResult.exitCode == 0) {
         debugPrint("Successfully dialed VPN via SSTP.");
         return true;
      } else {
         debugPrint("Failed to dial VPN Profile: ${dialResult.stderr} \n ${dialResult.stdout}");
         return false;
      }

    } catch (e) {
      debugPrint("Failed to connect natively via PowerShell: $e");
      return false;
    }
  }

  static Future<void> disconnect() async {
    try {
      // 1. Disconnect any active rasdial connection for our profile
      await Process.run('rasdial', [
        _profileName,
        '/DISCONNECT'
      ]);

      // 2. Remove the Windows VPN Profile entirely
      await Process.run('powershell', [
        '-Command',
        'Remove-VpnConnection -Name "$_profileName" -Force -PassThru'
      ]);
      
      debugPrint("Disconnected and cleaned up VPN profile.");
    } catch (e) {
      debugPrint("Failed to disconnect natively via PowerShell: $e");
    }
  }
}
