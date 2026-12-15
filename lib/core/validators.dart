class WmValidators {
  static const int maxUploadBytes = 5 * 1024 * 1024; // 5 MB
  static const Set<String> allowedExtensions = {'jpg', 'jpeg', 'png', 'pdf'};

  static String? validateOtp(String code) {
    if (code.length != 6 || int.tryParse(code) == null) {
      return 'Enter a valid 6-digit code.';
    }
    return null;
  }

  static String? validateDocumentFile({
    required String fileName,
    required int fileBytes,
  }) {
    final parts = fileName.split('.');
    final ext = parts.length > 1 ? parts.last.toLowerCase() : '';
    if (!allowedExtensions.contains(ext)) {
      return 'Unsupported format. Upload JPG, PNG, or PDF (up to 5 MB).';
    }
    if (fileBytes <= 0 || fileBytes > maxUploadBytes) {
      return 'File must be 5 MB or smaller.';
    }
    return null;
  }
}
