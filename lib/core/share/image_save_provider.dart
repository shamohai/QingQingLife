import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'image_save_service.dart';

final imageSaveServiceProvider = Provider<ImageSaveService>((ref) => ImageSaveService());
