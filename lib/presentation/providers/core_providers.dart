import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/dio_client.dart';
import '../../core/storage/storage_service.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/followup_repository.dart';
import '../../data/repositories/icp_repository.dart';
import '../../data/repositories/lead_repository.dart';
import '../../data/repositories/notification_repository.dart';
import '../../data/repositories/target_repository.dart';

import 'auth_provider.dart';

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService();
});

final Provider<DioClient> dioClientProvider = Provider<DioClient>((ref) {
  final storage = ref.watch(storageServiceProvider);
  return DioClient(
    storageService: storage,
    onSessionExpired: () =>
        ref.read(authProvider.notifier).handleSessionExpired(),
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    dio: ref.watch(dioClientProvider).dio,
    storageService: ref.watch(storageServiceProvider),
  );
});

final leadRepositoryProvider = Provider<LeadRepository>((ref) {
  return LeadRepository(dio: ref.watch(dioClientProvider).dio);
});

final followupRepositoryProvider = Provider<FollowupRepository>((ref) {
  return FollowupRepository(dio: ref.watch(dioClientProvider).dio);
});

final targetRepositoryProvider = Provider<TargetRepository>((ref) {
  return TargetRepository(dio: ref.watch(dioClientProvider).dio);
});

final icpRepositoryProvider = Provider<IcpRepository>((ref) {
  return IcpRepository(dio: ref.watch(dioClientProvider).dio);
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(dio: ref.watch(dioClientProvider).dio);
});
