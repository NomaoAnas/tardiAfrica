class Validators {
  Validators._();

  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "L'email est requis";
    }
    final regex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!regex.hasMatch(value.trim())) {
      return "Email invalide";
    }
    return null;
  }

  static String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Le numéro de téléphone est requis";
    }
    final regex = RegExp(r'^\+?[0-9]{8,15}$');
    if (!regex.hasMatch(value.trim())) {
      return "Numéro de téléphone invalide";
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return "Le mot de passe est requis";
    }
    if (value.length < 8) {
      return "Le mot de passe doit contenir au moins 8 caractères";
    }
    return null;
  }

  static String? validateRequired(String? value, {String fieldName = "Ce champ"}) {
    if (value == null || value.trim().isEmpty) {
      return "$fieldName est requis";
    }
    return null;
  }

  static String? validatePositiveNumber(String? value, {String fieldName = "La valeur"}) {
    if (value == null || value.trim().isEmpty) {
      return "$fieldName est requise";
    }
    final number = double.tryParse(value);
    if (number == null || number <= 0) {
      return "$fieldName doit être un nombre positif";
    }
    return null;
  }
}