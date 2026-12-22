class SelfMatchException implements Exception {
  final int playerId;
  const SelfMatchException(this.playerId);

  @override
  String toString() =>
      'SelfMatchException: Pemain (id=$playerId) tidak boleh melawan dirinya sendiri.';
}

class InvalidPlayerNameException implements Exception {
  final String message;
  const InvalidPlayerNameException(this.message);

  @override
  String toString() => 'InvalidPlayerNameException: $message';
}

class PlayerNotFoundException implements Exception {
  final int playerId;
  const PlayerNotFoundException(this.playerId);

  @override
  String toString() => 'PlayerNotFoundException: Pemain id=$playerId tidak ditemukan.';
}
