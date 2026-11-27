import 'dart:async';

/// Protocol-level transport abstraction between [Ventilator] and either
/// physical USB serial hardware (Android) or the clinical simulator (Demo/Web).
abstract class VentilatorTransport {
  /// Stream of CRLF-delimited protocol lines emitted by the device/simulator.
  Stream<String> get lines;

  /// Whether the underlying link is currently open/active.
  bool get isConnected;

  /// Whether this transport is backed by the built-in clinical simulator.
  bool get isDemo;

  /// Opens or scans for a connection.
  Future<void> connect();

  /// Closes the active connection.
  Future<void> disconnect();

  /// Writes a raw protocol command (e.g. `1.\n`, `v.450\n`).
  Future<void> write(String command);

  /// Releases stream controllers and native resources.
  Future<void> dispose();
}
