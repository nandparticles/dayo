class ExtensionRequest {
  const ExtensionRequest({
    required this.jarPath,
    required this.method,
    required this.arguments,
  });

  final String jarPath;
  final String method;
  final Map<String, Object?> arguments;
}

abstract interface class ExtensionRuntime {
  bool get isAvailable;

  Future<String> invoke(ExtensionRequest request);
}

class ExtensionRuntimeUnavailable implements Exception {
  const ExtensionRuntimeUnavailable(this.message);

  final String message;

  @override
  String toString() => message;
}

class UnavailableExtensionRuntime implements ExtensionRuntime {
  const UnavailableExtensionRuntime();

  @override
  bool get isAvailable => false;

  @override
  Future<String> invoke(ExtensionRequest request) {
    throw const ExtensionRuntimeUnavailable(
      'The native extension bridge is not connected yet. '
      'No extension request was executed.',
    );
  }
}
