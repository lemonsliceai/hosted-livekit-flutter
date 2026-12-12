// Avoid editing. Part of the interface to LemonSlice: updates from LemonSlice replace this file.

import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';
import 'room.dart';

/// Portrait for any base model, bust for roleplay. Each zoom is included once.
List<String> variantsForModels(List<LemonSliceVideoModel> models) => [
  if (models.any((model) => model != LemonSliceVideoModel.roleplay)) 'portrait',
  if (models.contains(LemonSliceVideoModel.roleplay)) 'bust',
];

/// The crop id a model uses.
String variantFor(LemonSliceVideoModel model) => model == LemonSliceVideoModel.roleplay ? 'bust' : 'portrait';

class AvatarVariantRequest {
  const AvatarVariantRequest({required this.avatarVariantUrl, this.headers});

  /// Absolute URL of the route on your backend that wraps `createAvatarVariantHandler`.
  final String avatarVariantUrl;
  final RequestHeaders? headers;
}

final Map<String, Map<String, String>> _cache = {};

String _cacheKey(String imageUrl, List<LemonSliceVideoModel> models) =>
    '$imageUrl\n${variantsForModels(models).join(',')}';

/// Crops already prepared for this image since the app launched.
Map<String, String>? cachedAvatarVariants(String imageUrl, List<LemonSliceVideoModel> models) =>
    _cache[_cacheKey(imageUrl, models)];

Future<Map<String, String>> _postAvatarVariants(
  AvatarVariantRequest request,
  String imageUrl,
  List<String> variantIds,
  bool generate,
) async {
  final response = await http.post(
    Uri.parse(request.avatarVariantUrl),
    headers: {...await resolveHeaders(request.headers), 'Content-Type': 'application/json'},
    body: jsonEncode({'image_url': imageUrl, 'variant_ids': variantIds, 'generate': generate}),
  );
  Object? payload;
  try {
    payload = jsonDecode(response.body);
  } catch (_) {
    payload = null;
  }
  final images = payload is Map ? payload['images'] : null;
  final ok = response.statusCode >= 200 && response.statusCode < 300;
  if (!ok || images is! Map) {
    final error = payload is Map ? payload['error'] : null;
    throw Exception(error is String && error.isNotEmpty ? error : 'Could not prepare the avatar');
  }
  return {
    for (final entry in images.entries)
      if (entry.key is String && entry.value is String) entry.key as String: entry.value as String,
  };
}

/// Looks up existing crops, then generates the missing ones. [onLookup] fires as soon as the lookup
/// returns, with whatever was found (possibly nothing), so the caller can stop waiting on it.
Future<Map<String, String>> loadAvatarVariants(
  AvatarVariantRequest request,
  String imageUrl,
  List<LemonSliceVideoModel> models,
  void Function(Map<String, String> found) onLookup,
) async {
  final variantIds = variantsForModels(models);
  final found = await _postAvatarVariants(request, imageUrl, variantIds, false);
  onLookup(found);
  final missing = variantIds.where((id) => !found.containsKey(id)).toList();
  final images = missing.isEmpty
      ? found
      : {...found, ...await _postAvatarVariants(request, imageUrl, missing, true)};
  if (variantIds.any((id) => !images.containsKey(id))) throw Exception('Could not prepare the avatar');
  _cache[_cacheKey(imageUrl, models)] = images;
  return images;
}
