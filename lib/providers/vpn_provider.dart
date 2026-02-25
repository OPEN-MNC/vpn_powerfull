import 'package:flutter/material.dart';
import 'dart:io';
import '../models/vpn_server.dart';
import '../services/vpn_gate_service.dart';
import '../services/native/native_vpn_engine.dart';

import 'dart:async';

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

  // Concurrent port scanner that sweeps the top 30 servers concurrently
  // and returns the absolute fastest server that actively responds on Port 443.
  Future<VpnServer?> _findFastestWorkingServer(List<VpnServer> servers) async {
    final completer = Completer<VpnServer?>();
    int completedCount = 0;
    final serversToTest = servers.take(30).toList();

    for (var server in serversToTest) {
      if (_vpnState != VpnState.connecting) {
        if (!completer.isCompleted) completer.complete(null);
        break;
      }
      
      Socket.connect(server.hostName, 443, timeout: const Duration(seconds: 2)).then((socket) {
        socket.destroy();
        if (!completer.isCompleted) {
          debugPrint("Found active SSTP server instantly: ${server.hostName}");
          completer.complete(server);
        }
      }).catchError((_) {
        // Port blocked
      }).whenComplete(() {
        completedCount++;
        if (completedCount == serversToTest.length && !completer.isCompleted) {
          completer.complete(null);
        }
      });
    }

    return completer.future;
  }

  Future<void> connect() async {
    if (_availableServers.isEmpty) return;
    
    _vpnState = VpnState.connecting;
    VpnServer? targetServer = _selectedServer ?? _availableServers.first;
    notifyListeners();

    bool success = false;
    if (Platform.isWindows) {
      // 1. Instantly check the target server independently
      bool isTargetOpen = false;
      try {
        final socket = await Socket.connect(targetServer.hostName, 443, timeout: const Duration(milliseconds: 2000));
        socket.destroy();
        isTargetOpen = true;
      } catch (_) {}

      if (isTargetOpen) {
        debugPrint("Target server is open. Dialing natively...");
        success = await NativeVpnEngine.connect(targetServer);
      }
      
      // 2. If the user's target fails/is blocked, sweep the top 30 network servers instantly in parallel computation
      if (!success && _vpnState == VpnState.connecting) {
        debugPrint("Target server blocked. Executing 30-Server Parallel Sweep...");
        final fallbackServer = await _findFastestWorkingServer(_availableServers);
        
        if (fallbackServer != null && _vpnState == VpnState.connecting) {
           debugPrint("Dialing fastest detected node: ${fallbackServer.hostName}");
           success = await NativeVpnEngine.connect(fallbackServer);
           if (success) {
             _selectedServer = fallbackServer; // Update UI to correctly display the auto-routed server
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
