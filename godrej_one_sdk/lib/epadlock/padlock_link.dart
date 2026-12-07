/// A connection to one E-Padlock that can send commands and hear replies —
/// over Bluetooth ([BlePadlockLink]) or simulated ([SimulatedPadlockLink]).
abstract class PadlockLink {
  /// Every notification from the lock, as text.
  Stream<String> get messages;

  /// Connection changes. Emits [PadlockLinkState.disconnected] when the lock
  /// goes out of range or is switched off.
  Stream<PadlockLinkState> get states;

  /// Connects and gets ready to [send]. Throws if it can't.
  Future<void> connect();

  /// Writes one command. Replies arrive on [messages].
  Future<void> send(String command);

  Future<void> disconnect();

  /// Releases everything; the link can't be used afterwards.
  Future<void> dispose();
}

enum PadlockLinkState { disconnected, connecting, connected }

/// The link failed in a way the user should hear about.
class PadlockLinkException implements Exception {
  const PadlockLinkException(this.message);
  final String message;

  @override
  String toString() => message;
}
