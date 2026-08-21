import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  Future<PermissionStatus> requestMicrophone() => Permission.microphone.request();

  Future<PermissionStatus> requestStorageIfNeeded() async {
    if (await Permission.storage.status == PermissionStatus.granted) {
      return PermissionStatus.granted;
    }
    return Permission.storage.request();
  }

  Future<bool> openSettings() => openAppSettings();
}
