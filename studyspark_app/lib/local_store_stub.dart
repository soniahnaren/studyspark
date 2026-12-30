// In-memory storage stub for non-web platforms (Android/iOS/desktop/tests).
final Map<String, String> _memory = {};

String? storageRead(String key) => _memory[key];
void storageWrite(String key, String value) => _memory[key] = value;
void storageRemove(String key) => _memory.remove(key);
