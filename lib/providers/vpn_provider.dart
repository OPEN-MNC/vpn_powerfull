import 'package:flutter/material.dart';
import 'dart:io';
import '../models/vpn_server.dart';
import '../services/vpn_gate_service.dart';
import '../services/native/native_vpn_engine.dart';

enum VpnState { disconnected, connecting, connected, error }

class VpnProvider extends ChangeNotifier {
  VpnState _vpnState = VpnState.disconnected;
  VpnServer? _selectedServer;
  List<VpnServer> _availableServers = [];
  bool _isLoadingServers = false;

  VpnState get vpnState => _vpnState;
  VpnServer? get selectedServer => _selectedServer;
  List<VpnServer> get availableServers => _availableServers;
  bool get isLoadingServers => _isLoadingServers;

  Future<void> fetchServers() async {
    _isLoadingServers = true;
    notifyListeners();
    try {
      _availableServers = await VpnGateService.getVpnServers();
      if (_availableServers.isNotEmpty && _selectedServer == null) {
        _selectedServer = _availableServers.first;
      }
    } catch (e) {
      debugPrint("Error fetching servers: $e");
    } finally {
      _isLoadingServers = false;
      notifyListeners();
    }
  }

  void selectServer(VpnServer server) {
    _selectedServer = server;
    notifyListeners();
  }

  Future<void> connect() async {
    if (_availableServers.isEmpty) return;
    
    _vpnState = VpnState.connecting;
    VpnServer? targetServer = _selectedServer ?? _availableServers.first;
    notifyListeners();

    bool success = false;
    if (Platform.isWindows) {
      success = await NativeVpnEngine.connect(targetServer);
      
      // 2. If it fails, fallback scan through the top servers (SSTP is only supported by ~20% of VPN Gate nodes)
      if (!success) {
        debugPrint("Selected server failed. Trying fallbacks...");
        for (int i = 0; i < _availableServers.length; i++) {
          // Allow the user to cancel the connection loop midway through scanning
          if (_vpnState != VpnState.connecting) {
             debugPrint("Connection attempt aborted by user.");
             break;
          }

          final fallbackServer = _availableServers[i];
          if (fallbackServer.ip == targetServer.ip) continue; // Skip if already tried
          
          // We will scan up to 20 servers max to find a working SSTP node
          if (i > 20) break;
          
          debugPrint("Fallback attempt with server: ${fallbackServer.ip}");
          success = await NativeVpnEngine.connect(fallbackServer);
          if (success) {
            _selectedServer = fallbackServer; // Update the UI to show the actually connected server
            break;
          }
        }
      }

      if (!success && _vpnState == VpnState.connecting) {
        await Future.delayed(const Duration(seconds: 1));
      }
    } else {
      // Mock for other platforms for now
      await Future.delayed(const Duration(seconds: 3));
      success = true; 
    }

    _vpnState = success ? VpnState.connected : VpnState.error;
    notifyListeners();
  }

  Future<void> disconnect() async {
    if (Platform.isWindows) {
      await NativeVpnEngine.disconnect();
    }
    _vpnState = VpnState.disconnected;
    notifyListeners();
  }
}
