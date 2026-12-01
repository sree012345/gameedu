import 'package:get_it/get_it.dart';

import 'data/services/notifications_service.dart';
import 'presentation/bloc/notifications_bloc.dart';

/// Same style as your _initEventsDependencies().
/// Copy the body into your service locator file, or call this function.
void initNotificationsDependencies() {
  final serviceLocator = GetIt.instance; // use your own `serviceLocator` if different

  if (!serviceLocator.isRegistered<NotificationsService>()) {
    serviceLocator.registerLazySingleton<NotificationsService>(
      () => NotificationsService(
        // Optional: use your own session instead of FirebaseAuth
        // userIdLoader: () async => yourUid,
      ),
    );
  }
  if (!serviceLocator.isRegistered<NotificationsBloc>()) {
    serviceLocator.registerFactory<NotificationsBloc>(
      () => NotificationsBloc(service: serviceLocator<NotificationsService>()),
    );
  }
}
