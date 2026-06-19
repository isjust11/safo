import 'package:safo/core/constants/app_constants.dart';

class DocumentLimitException implements Exception {
  const DocumentLimitException();

  @override
  String toString() =>
      'Free tier allows up to ${AppConstants.freeDocumentLimit} documents';
}
