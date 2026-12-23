class FieldValidator {
  // AuthProvider auth = Provider.of<AuthProvider>(Get.context!, listen: false);
  static String? validateEmail(String value) {
    value = value.toLowerCase();
    if (value.isEmpty) {
      return "Email is required";
    }
    if (!RegExp(
      r"[a-z0-9!#$%&'*+/=?^_`{|}~-]+(?:\.[a-z0-9!#$%&'*+/=?^_`{|}~-]+)"
      r"*@(?:[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.)+[a-z0-9](?:[a-z0-9-]*[a-z0-9])?",
    ).hasMatch(value.trim())) {
      return "Please enter a valid email address";
    }
    return null;
  }

  static String? validatePassword(String value) {
    if (value.isEmpty) return "Password is required";
    if (value.length < 6) return "Password is too short";

    return null;
  }

  /// Rules for a new password: at least 8 characters, with a letter and a
  /// number. Shown up front as helper text so nobody has to guess.
  static const String newPasswordHint =
      "At least 8 characters, with a letter and a number";

  static String? validateNewPassword(String? value) {
    final password = value ?? "";
    if (password.isEmpty) return "Create a password";
    if (password.length < 8) return "Use at least 8 characters";
    if (!password.contains(RegExp(r"[A-Za-z]"))) {
      return "Add at least one letter";
    }
    if (!password.contains(RegExp(r"[0-9]"))) return "Add at least one number";
    return null;
  }

  static String? validatePasswordMatch(String value, String pass2) {
    if (value.isEmpty) return "Type the password again";
    if (value != pass2) {
      return "Password doesn't match";
    }
    return null;
  }

  static String? validateFirstName(String value) {
    if (value.isEmpty) return "First name is required";

    return null;
  }

  static String? validateDateOfBirth(String? value) {
    if (value == null || value.isEmpty) {
      return "DOB is Required";
    }
    return null;
  }

  static String? validateEmptyField(String? value) {
    if (value == null || value.isEmpty) {
      return "This Field is Required";
    }
    return null;
  }

  static String? validateStartDate(String? value) {
    if (value == null || value.isEmpty) {
      return "Please Select Start Date";
    }
    return null;
  }

  static String? validateStartTime(String? value) {
    if (value == null || value.isEmpty) {
      return "Please Select Start Time";
    }
    return null;
  }

  static String? validateEndTime(String? value) {
    if (value == null || value.isEmpty) {
      return "Please Select End Time";
    }
    return null;
  }

  /// Parses a typed amount, ignoring currency symbols, spaces and thousands
  /// separators ("Rs 1,250.50" -> 1250.5). Returns `null` if no number.
  static double? parseAmount(String? value) {
    if (value == null) return null;
    final cleaned = value.replaceAll(RegExp(r"[^0-9.]"), "");
    return cleaned.isEmpty ? null : double.tryParse(cleaned);
  }

  static String? validateAmount(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Amount is Required";
    }
    final amount = parseAmount(value);
    if (amount == null) {
      return "Please enter a valid amount";
    }
    if (amount <= 0) {
      return "Amount must be greater than 0";
    }
    return null;
  }

  static String? validateEndDate(String? value) {
    if (value == null || value.isEmpty) {
      return "Please Select End Date";
    }
    return null;
  }

  static String? validateDescription(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Description is Required";
    }
    return null;
  }

  static String? validateLastName(String value) {
    if (value.isEmpty) return "Last name is required";
    if (value.length <= 2) {
      return "Last name is too short";
    }

    return null;
  }

  static String? validateFullName(String value) {
    if (value.isEmpty) {
      return 'Please enter your full name';
    }

    if (value.length <= 3) {
      return 'Name must be greater than 3 characters';
    }

    if (!RegExp(r"^[A-Za-z ]{2,25}$").hasMatch(value)) {
      return 'Incorrect full name';
    }

    return null;
  }

  static String? validateUserName(String value) {
    if (value.isEmpty) return "User name is required";
    if (value.length <= 1) {
      return "User name is too short";
    }

    return null;
  }

  static String? validateHeight(String value) {
    if (value.isEmpty) return "Height is required";
    return null;
  }

  static String? validateWidth(String value) {
    if (value.isEmpty) return "Width is required";
    return null;
  }

  static String? validateWeight(String value) {
    if (value.isEmpty) return "Weight is required";
    return null;
  }

  static String? validatePinCode(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "PIN code is required";
    }
    if (!RegExp(r"^\d{4,10}$").hasMatch(value.trim())) {
      return "Please enter a valid PIN code";
    }
    return null;
  }

  static String? validatePhoneNumber(String value) {
    if (value.isEmpty) return "Phone number is required";
    Pattern pattern = r'(^(?:[+0]9)?[0-9]{9,20}$)';
    RegExp regex = RegExp(pattern.toString());
    if (!regex.hasMatch(value.trim())) {
      return "Please enter a valid phone number";
    }
    return null;
  }
}
