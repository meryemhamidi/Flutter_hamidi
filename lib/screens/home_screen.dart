import 'dart:io';
import 'package:flutter/material.dart';
import '../services/user_session.dart';
import '../components/profile_dialog.dart';
import '../components/theme_dialogs.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Method to refresh state when profile updates
  void _handleProfileUpdate() {
    setState(() {});
  }

  Widget _buildDrawerAvatar() {
    final session = UserSession.instance;

    if (session.isUsingBadge) {
      String name = session.username;
      if (name.isEmpty) name = "User";
      int count = session.badgeConfig.letterCount;
      String badgeText = name
          .substring(0, name.length < count ? name.length : count)
          .toUpperCase();

      return CircleAvatar(
        radius: 40,
        backgroundColor: session.badgeConfig.color,
        child: Padding(
          padding: const EdgeInsets.all(4.0),
          child: FittedBox(
            fit: BoxFit.contain,
            child: Text(
              badgeText,
              style: TextStyle(
                fontSize: session.badgeConfig.fontSize,
                color: Colors.white,
                fontWeight: session.badgeConfig.isBold
                    ? FontWeight.bold
                    : FontWeight.normal,
                fontStyle: session.badgeConfig.isItalic
                    ? FontStyle.italic
                    : FontStyle.normal,
                fontFamily: session.badgeConfig.fontFamily,
              ),
            ),
          ),
        ),
      );
    } else if (session.profileImagePath != null) {
      return CircleAvatar(
        radius: 40,
        backgroundImage: FileImage(File(session.profileImagePath!)),
      );
    } else {
      // Default Asset
      return const CircleAvatar(
        radius: 40,
        backgroundImage: AssetImage('assets/images/avatar.png'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home Page'),
        centerTitle: true,
        backgroundColor: Colors.teal,
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: Colors.teal),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildDrawerAvatar(),

                  Text(
                    UserSession.instance.username,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    UserSession.instance.email,
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text('Fruits Classifier'),
              onTap: () {
                Navigator.pop(context); // close drawer
                Navigator.pushNamed(context, '/fruits');
              },
            ),

            ListTile(
              leading: const Icon(Icons.home),
              title: const Text('Emsi CHATBOT'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/chatbot');
              },
            ),
            const Divider(color: Colors.grey),
            ListTile(
              leading: const Icon(Icons.account_circle),
              title: const Text('Profile'),
              onTap: () {
                Navigator.pop(
                  context,
                ); // Close drawer logic moved inside dialog? No, keep it clean.
                // Open Profile Dialog
                showDialog(
                  context: context,
                  builder: (context) =>
                      ProfileDialog(onUpdate: _handleProfileUpdate),
                );
              },
            ),
            ExpansionTile(
              leading: const Icon(Icons.settings),
              title: const Text('Settings'),
              children: [
                ListTile(
                  leading: const Icon(Icons.color_lens),
                  title: const Text('Theme Style'),
                  onTap: () {
                    // Open Theme Color Dialog
                    ThemeDialogs.showThemeColorDialog(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.dark_mode),
                  title: const Text('Dark Theme'),
                  onTap: () {
                    // Open Dark Mode Dialog
                    ThemeDialogs.showDarkModeDialog(context);
                  },
                ),
              ],
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () {
                // Handle logout action
                UserSession.instance.clear();
                Navigator.pop(context);
                Navigator.pushReplacementNamed(context, '/login');
              },
            ),
          ],
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              UserSession.instance.themeColor.withOpacity(0.1),
              UserSession.instance.backgroundColor,
            ],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome Header
              Text(
                "Welcome,",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w300,
                  color: Colors.grey[700],
                ),
              ),
              const SizedBox(height: 5),
              Text(
                UserSession.instance.username,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: UserSession.instance.themeColor,
                ),
              ),
              const SizedBox(height: 30),

              // Grid
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 550),
                  child: GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.3, // slimmer cards for a tighter dashboard
                    children: [
                      _buildDashboardCard(
                        title: "Fruits Classifier",
                        icon: Icons.eco,
                        color: Colors.green,
                        onTap: () => Navigator.pushNamed(context, '/fruits'),
                      ),
                      _buildDashboardCard(
                        title: "AI Chatbot",
                        icon: Icons.chat_bubble_outline,
                        color: Colors.blueAccent,
                        onTap: () => Navigator.pushNamed(context, '/chatbot'),
                      ),
                      _buildDashboardCard(
                        title: "Profile",
                        icon: Icons.person_outline,
                        color: Colors.orangeAccent,
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (context) =>
                                ProfileDialog(onUpdate: _handleProfileUpdate),
                          );
                        },
                      ),
                      _buildDashboardCard(
                        title: "Settings",
                        icon: Icons.settings_outlined,
                        color: Colors.grey,
                        onTap: () =>
                            ThemeDialogs.showThemeColorDialog(context),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDashboardCard({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 40, color: color),
              ),
              const SizedBox(height: 15),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
