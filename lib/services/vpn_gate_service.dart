import 'package:http/http.dart' as http;
import '../models/vpn_server.dart';

class VpnGateService {
  static const String _vpnGateApiUrl = 'http://www.vpngate.net/api/iphone/';

  static Future<List<VpnServer>> getVpnServers() async {
    try {
      final response = await http.get(Uri.parse(_vpnGateApiUrl));
      if (response.statusCode == 200) {
        final lines = response.body.split('\n');
        List<VpnServer> servers = [];
        
        // Skip header lines (usually row index 0 is "*vpn_servers", row 1 is headers)
        for (int i = 2; i < lines.length; i++) {
          final line = lines[i];
          if (line.trim().isEmpty || line.startsWith('*')) continue;
          
          final columns = line.split(',');
          if (columns.length >= 15) {
            var server = VpnServer.fromCsvRow(columns);
            // Verify we actually captured a valid hostname string format and the server is actually alive (ping > 0).
            if (server.hostName.isNotEmpty && server.ping > 0) {
              // Ensure we enforce the .opengw.net suffix if they just provide the prefix
              if (!server.hostName.contains('.')) {
                // VPN Gate sometimes only gives the prefix 'public-vpn-123'
                // The full DNS is always prefix + .opengw.net
                server = VpnServer.fromCsvRow([
                  '${server.hostName}.opengw.net',
                  ...columns.sublist(1)
                ]);
              }
              servers.add(server);
            }
          }
        }
        
        // Sort by ping ascending
        servers.sort((a, b) => a.ping.compareTo(b.ping));
        return servers;
      } else {
        throw Exception('Failed to load VPN servers');
      }
    } catch (e) {
      throw Exception('Failed to connect to VPN Gate API: $e');
    }
  }
}
