enum ConnectionStatus { disconnected, connecting, connected, error }

class DeviceConnectionState {
  final ConnectionStatus status;
  final String? deviceIp;
  final String? errorMessage;

  const DeviceConnectionState({
    required this.status,
    this.deviceIp,
    this.errorMessage,
  });

  const DeviceConnectionState.disconnected()
    : status = ConnectionStatus.disconnected,
      deviceIp = null,
      errorMessage = null;

  const DeviceConnectionState.connecting(String ip)
    : status = ConnectionStatus.connecting,
      deviceIp = ip,
      errorMessage = null;

  const DeviceConnectionState.connected(String ip)
    : status = ConnectionStatus.connected,
      deviceIp = ip,
      errorMessage = null;

  const DeviceConnectionState.error(String message)
    : status = ConnectionStatus.error,
      deviceIp = null,
      errorMessage = message;

  bool get isConnected => status == ConnectionStatus.connected;
  bool get isConnecting => status == ConnectionStatus.connecting;
}
