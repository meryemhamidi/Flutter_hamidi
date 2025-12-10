import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/user_session.dart';

class ProfileDialog extends StatefulWidget {
  final VoidCallback onUpdate; // Callback to refresh parent UI

  const ProfileDialog({super.key, required this.onUpdate});

  @override
  State<ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileDialogState extends State<ProfileDialog> {
  late TextEditingController _usernameController;
  
  // Local state for editing
  String? _tempImagePath;
  bool _tempIsUsingBadge = false;
  late BadgeConfig _tempBadgeConfig;
  
  // Custom Colors for Badge
  final List<Color> _badgeColors = [
    Colors.blue,
    Colors.red,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.teal,
    Colors.black,
  ];

  @override
  void initState() {
    super.initState();
    // Initialize with current session data
    _usernameController = TextEditingController(text: UserSession.instance.username);
    _tempImagePath = UserSession.instance.profileImagePath;
    _tempIsUsingBadge = UserSession.instance.isUsingBadge;
    
    // Copy current badge config
    final currentConfig = UserSession.instance.badgeConfig;
    _tempBadgeConfig = BadgeConfig(
      color: currentConfig.color,
      fontSize: currentConfig.fontSize,
      letterCount: currentConfig.letterCount,
      fontFamily: currentConfig.fontFamily,
      isBold: currentConfig.isBold,
      isItalic: currentConfig.isItalic,
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    // Check for Desktop limitations regarding Camera
    if (source == ImageSource.camera && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
       if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Camera is not supported on Desktop devices. Please use Gallery."),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: source);

      if (pickedFile != null) {
        setState(() {
          _tempImagePath = pickedFile.path;
          _tempIsUsingBadge = false; // Auto-switch to image mode if picked
        });
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error picking image: ${e.toString()}")),
        );
      }
    }
  }

  void _saveChanges() {
    // Directly update session to ensure nulls are handled correctly (Reset to default)
    UserSession.instance.setUser(UserSession.instance.email, _usernameController.text.trim());
    UserSession.instance.profileImagePath = _tempImagePath;
    UserSession.instance.isUsingBadge = _tempIsUsingBadge;
    UserSession.instance.badgeConfig = _tempBadgeConfig;
    
    widget.onUpdate(); // Notify home screen
    Navigator.pop(context);
  }

  void _resetToDefault() {
    setState(() {
      _usernameController.text = UserSession.instance.username; // Revert name? Or keep? "Back to default" usually means factory settings or undo changes.
      // Requirements said "undoes any modification done" -> imply revert to session state OR reset to app defaults.
      // Re-reading request: "make sure to have a back to default button,wich undoes any modification done"
      // Interpretation: Revert to the state BEFORE opening the dialog (Discard changes) OR Reset everything to null/default. 
      // User said "back to default", implying a Reset. Let's implementing resetting to Default (No custom image, no badge, original name).
      
      // Actually, standard "Cancel" is discard. "Back to default" implies clearing custom avatars.
       _tempImagePath = null;
       _tempIsUsingBadge = false;
       _tempBadgeConfig = BadgeConfig();
    });
  }

  Widget _buildAvatarPreview() {
    if (_tempIsUsingBadge) {
       String name = _usernameController.text.trim();
       if (name.isEmpty) name = "User";
       int count = _tempBadgeConfig.letterCount;
       String badgeText = name.substring(0, name.length < count ? name.length : count).toUpperCase();

       return CircleAvatar(
         radius: 50,
         backgroundColor: _tempBadgeConfig.color,
         child: Padding(
           padding: const EdgeInsets.all(8.0),
           child: FittedBox(
             fit: BoxFit.contain,
             child: Text(
               badgeText,
               style: TextStyle(
                 fontSize: _tempBadgeConfig.fontSize,
                 color: Colors.white,
                 fontWeight: _tempBadgeConfig.isBold ? FontWeight.bold : FontWeight.normal,
                 fontStyle: _tempBadgeConfig.isItalic ? FontStyle.italic : FontStyle.normal,
                 fontFamily: _tempBadgeConfig.fontFamily,
               ),
             ),
           ),
         ),
       );
    } else if (_tempImagePath != null) {
      return CircleAvatar(
        radius: 50,
        backgroundImage: FileImage(File(_tempImagePath!)),
      );
    } else {
      // Default Asset
      return const CircleAvatar(
        radius: 50,
        backgroundImage: AssetImage('assets/images/avatar.png'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text("Edit Profile", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.teal)),
                const SizedBox(height: 20),
                
                // Avatar Preview
                _buildAvatarPreview(),
                
                const SizedBox(height: 20),
                
                // Toggle Mode
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ChoiceChip(
                      label: const Text("Image"),
                      selected: !_tempIsUsingBadge,
                      onSelected: (val) => setState(() => _tempIsUsingBadge = !val),
                    ),
                    const SizedBox(width: 10),
                    ChoiceChip(
                      label: const Text("Badge"),
                      selected: _tempIsUsingBadge,
                      onSelected: (val) => setState(() => _tempIsUsingBadge = val),
                    ),
                  ],
                ),
                
                const SizedBox(height: 10),
                
                if (!_tempIsUsingBadge) ...[
                   // Image Controls
                   Row(
                     mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                     children: [
                       ElevatedButton.icon(
                         onPressed: () => _pickImage(ImageSource.gallery),
                         icon: const Icon(Icons.photo_library),
                         label: const Text("Gallery"),
                       ),
                       ElevatedButton.icon(
                         onPressed: () => _pickImage(ImageSource.camera),
                         icon: const Icon(Icons.camera_alt),
                         label: const Text("Camera"),
                       ),
                     ],
                   )
                ] else ...[
                   // Badge Controls
                   const Align(alignment: Alignment.centerLeft, child: Text("Badge Color")),
                   SingleChildScrollView(
                     scrollDirection: Axis.horizontal,
                     child: Row(
                       children: _badgeColors.map((color) {
                         return Padding(
                           padding: const EdgeInsets.all(4.0),
                           child: InkWell(
                             onTap: () => setState(() => _tempBadgeConfig.color = color),
                             child: CircleAvatar(
                               backgroundColor: color,
                               radius: 15,
                               child: _tempBadgeConfig.color == color ? const Icon(Icons.check, color: Colors.white, size: 16) : null,
                             ),
                           ),
                         );
                       }).toList(),
                     ),
                   ),
                   const SizedBox(height: 10),
                   
                   Row(
                     children: [
                       const Text("Letters: "),
                       DropdownButton<int>(
                         value: _tempBadgeConfig.letterCount,
                         items: [1,2,3,4,5].map((i) => DropdownMenuItem(value: i, child: Text("$i"))).toList(),
                         onChanged: (val) => setState(() => _tempBadgeConfig.letterCount = val!),
                       )
                     ],
                   ),
                   
                   const Text("Font Size"),
                   Slider(
                     value: _tempBadgeConfig.fontSize,
                     min: 10,
                     max: 100, // Increased max since we use FittedBox
                     onChanged: (val) => setState(() => _tempBadgeConfig.fontSize = val),
                   ),
                   
                   const Divider(),
                   const Text("Style"),
                   Wrap(
                     spacing: 10,
                     children: [
                        DropdownButton<String>(
                         value: _tempBadgeConfig.fontFamily,
                         items: ['Roboto', 'Courier', 'Times New Roman', 'Georgia', 'Verdana']
                             .map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
                         onChanged: (val) => setState(() => _tempBadgeConfig.fontFamily = val!),
                        ),
                        FilterChip(
                          label: const Text("Bold"),
                          selected: _tempBadgeConfig.isBold,
                          onSelected: (val) => setState(() => _tempBadgeConfig.isBold = val),
                        ),
                        FilterChip(
                          label: const Text("Italic"),
                          selected: _tempBadgeConfig.isItalic,
                          onSelected: (val) => setState(() => _tempBadgeConfig.isItalic = val),
                        ),
                     ],
                   )
                ],
                
                const Divider(),
                
                // Text Fields
                TextField(
                  controller: _usernameController,
                  decoration: const InputDecoration(labelText: "Username", prefixIcon: Icon(Icons.person)),
                ),
                const SizedBox(height: 10),
                TextField(
                  enabled: false,
                  controller: TextEditingController(text: UserSession.instance.email),
                  decoration: const InputDecoration(labelText: "Email (Read-only)", prefixIcon: Icon(Icons.email)),
                ),
                
                const SizedBox(height: 20),
                
                // Actions
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: _resetToDefault,
                      child: const Text("Reset Default", style: TextStyle(color: Colors.red)),
                    ),
                    Row(
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text("Cancel"),
                        ),
                        ElevatedButton(
                          onPressed: _saveChanges,
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
                          child: const Text("Save"),
                        ),
                      ],
                    )
                  ],
                )
              ],
            ),
          ),
        ),
    );
  }
}
