import 'local_storage_service.dart';

LocalStorageService createPlatformStorage(String fileName) =>
    InMemoryLocalStorageService();
