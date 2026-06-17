import 'package:get_it/get_it.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/database_service.dart';
import '../../data/services/image_storage_service.dart';
import '../../data/services/notification_service.dart';
import '../../data/services/preferences_service.dart';
import '../../data/services/statistics_service.dart';
import '../../data/services/sync_service.dart';

final GetIt sl = GetIt.instance;

Future<void> setupDependencies() async {
  sl.registerLazySingleton<DatabaseService>(() => DatabaseService());
  sl.registerLazySingleton<AuthService>(() => AuthService());
  sl.registerLazySingleton<SyncService>(() => SyncService());
  sl.registerLazySingleton<ImageStorageService>(() => ImageStorageService());
  sl.registerLazySingleton<NotificationService>(() => NotificationService());
  sl.registerLazySingleton<StatisticsService>(() => const StatisticsService());

  final prefs = await PreferencesService.getInstance();
  sl.registerSingleton<PreferencesService>(prefs);
}