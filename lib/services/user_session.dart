import 'package:flutter/material.dart';

class BadgeConfig {
  Color color;
  double fontSize;
  int letterCount;
  String fontFamily;
  bool isBold;
  bool isItalic;

  BadgeConfig({
    this.color = Colors.blue,
    this.fontSize = 20.0,
    this.letterCount = 2,
    this.fontFamily = 'Roboto',
    this.isBold = true,
    this.isItalic = false,
  });
}

class UserSession extends ChangeNotifier {
  // Singleton instance
  static final UserSession _instance = UserSession._internal();

  factory UserSession() {
    return _instance;
  }

  UserSession._internal();

  static UserSession get instance => _instance;

  String? _email;
  String? _username;
  
  // Profile Data
  String? profileImagePath;
  bool isUsingBadge = false;
  BadgeConfig badgeConfig = BadgeConfig();
  
  // Theme Data
  Color themeColor = Colors.teal; // Primary Color (AppBars)
  Color backgroundColor = Colors.white; // Scaffold Background
  Color buttonColor = Colors.teal; // Elevated Buttons
  Color iconColor = Colors.teal; // Icons
  bool isDarkMode = false;

  // Getters
  String get email => _email ?? "Guest";
  String get username => _username ?? "Guest User";

  // Setters
  void setUser(String email, String username) {
    _email = email;
    _username = username;
    notifyListeners();
  }
  
  void updateTheme({
    Color? color, 
    Color? background,
    Color? button,
    Color? icon,
    bool? darkMode
  }) {
    debugPrint("DEBUG: updateTheme called with color:$color bg:$background btn:$button icon:$icon dark:$darkMode");
    if (color != null) themeColor = color;
    if (background != null) backgroundColor = background;
    if (button != null) buttonColor = button;
    if (icon != null) iconColor = icon;
    if (darkMode != null) isDarkMode = darkMode;
    notifyListeners();
    debugPrint("DEBUG: theme updated and listeners notified. New Primary: $themeColor");
  }
  
  void resetTheme() {
    themeColor = Colors.teal;
    backgroundColor = Colors.white;
    buttonColor = Colors.teal;
    iconColor = Colors.teal;
    isDarkMode = false;
    notifyListeners();
  }
  
  void updateProfile({
    String? newUsername,
    String? newImagePath,
    bool? useBadge,
    BadgeConfig? newBadgeConfig,
  }) {
    if (newUsername != null) _username = newUsername;
    if (newImagePath != null) profileImagePath = newImagePath;
    if (useBadge != null) isUsingBadge = useBadge;
    if (newBadgeConfig != null) badgeConfig = newBadgeConfig;
  }
  
  // Reset Profile to Default (Clear custom image/badge settings but keep identity)
  void resetProfile() {
      profileImagePath = null;
      isUsingBadge = false;
      badgeConfig = BadgeConfig(); // Reset to default config
  }

  // Clear session
  void clear() {
    _email = null;
    _username = null;
    profileImagePath = null;
    isUsingBadge = false;
    badgeConfig = BadgeConfig();
  }
}
