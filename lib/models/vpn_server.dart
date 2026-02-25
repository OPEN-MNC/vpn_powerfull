import 'dart:convert';

class VpnServer {
  final String hostName;
  final String ip;
  final int ping;
  final int speed;
  final String countryLong;
  final String countryShort;
  final int numVpnSessions;
  final String openVpnConfigDataBase64;

  VpnServer({
    required this.hostName,
    required this.ip,
    required this.ping,
    required this.speed,
    required this.countryLong,
    required this.countryShort,
    required this.numVpnSessions,
    required this.openVpnConfigDataBase64,
  });

  factory VpnServer.fromCsvRow(List<String> row) {
    return VpnServer(
      hostName: row[0],
      ip: row[1],
      ping: int.tryParse(row[3]) ?? 0,
      speed: int.tryParse(row[4]) ?? 0,
      countryLong: row[5],
      countryShort: row[6],
      numVpnSessions: int.tryParse(row[7]) ?? 0,
      openVpnConfigDataBase64: row[14],
    );
  }

  String get decodedConfig {
    try {
      return utf8.decode(base64Decode(openVpnConfigDataBase64));
    } catch (_) {
      return '';
    }
  }

  String get speedInMbps {
    double mbps = speed / 1000000;
    return '${mbps.toStringAsFixed(2)} Mbps';
  }
}
