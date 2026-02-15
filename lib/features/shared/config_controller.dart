import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/app_config_repository.dart';
import '../../core/network/bot_repository.dart';
import '../../core/utils/config_utils.dart';

final apiClientProvider = Provider<ApiClient>((Ref ref) {
  return ApiClient();
});

final appConfigRepositoryProvider = Provider<AppConfigRepository>(
  (Ref ref) {
    return AppConfigRepository(ref.watch(apiClientProvider));
  },
);

final botRepositoryProvider = Provider<BotRepository>(
  (Ref ref) {
    return BotRepository(ref.watch(apiClientProvider));
  },
);

final appConfigControllerProvider =
    AsyncNotifierProvider<AppConfigController, Map<String, dynamic>>(
  AppConfigController.new,
);

class AppConfigController extends AsyncNotifier<Map<String, dynamic>> {
  AppConfigRepository get _repository => ref.read(appConfigRepositoryProvider);

  @override
  Future<Map<String, dynamic>> build() async {
    final Map<String, dynamic> config = await _repository.getConfig();
    return ConfigUtils.normalizeConfig(config);
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard<Map<String, dynamic>>(() async {
      final Map<String, dynamic> config = await _repository.getConfig();
      return ConfigUtils.normalizeConfig(config);
    });
  }

  void replaceLocal(Map<String, dynamic> next) {
    final Map<String, dynamic> normalized = ConfigUtils.normalizeConfig(next);
    state = AsyncData<Map<String, dynamic>>(normalized);
  }

  Future<bool> replaceAndSave(Map<String, dynamic> next) async {
    final Map<String, dynamic> normalized = ConfigUtils.normalizeConfig(next);
    state = AsyncData<Map<String, dynamic>>(normalized);
    try {
      await _repository.saveConfig(normalized);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> saveCurrent() async {
    final Map<String, dynamic>? current = state.value;
    if (current == null) {
      return false;
    }
    try {
      await _repository.saveConfig(current);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> syncDrive() async {
    try {
      return await _repository.syncDrive();
    } catch (error) {
      return <String, dynamic>{
        'success': false,
        'message': error.toString(),
      };
    }
  }
}
