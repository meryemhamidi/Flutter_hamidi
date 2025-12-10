import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;
import '../services/user_session.dart';

class FruitScreen extends StatefulWidget {
  const FruitScreen({super.key});

  @override
  State<FruitScreen> createState() => _FruitScreenState();
}

class _FruitScreenState extends State<FruitScreen> {
  File? _imageFile;
  Uint8List? _webImage;
  List<MapEntry<String, double>> _predictions = [];
  bool _modelLoaded = false;
  late Interpreter _interpreter;
  List<String> _labels = [];
  final ImagePicker _picker = ImagePicker();

  // Adjust these according to your model's input size
  // Teachable Machine standard is usually 224x224
  final int inputHeight = 224;
  final int inputWidth = 224;

  @override
  void initState() {
    super.initState();
    _loadModel();
  }

  Future<void> _loadModel() async {
    try {
      _interpreter = await Interpreter.fromAsset('assets/models/fruit_model.tflite');
      
      if (!mounted) return;
      final rawLabels = await DefaultAssetBundle.of(context).loadString('assets/models/labels.txt');
      _labels = rawLabels
          .split('\n')
          .where((l) => l.trim().isNotEmpty)
          .map((l) => l.replaceAll(RegExp(r'^\d+\s+'), '').trim()) // Remove leading numbers
          .toList();
      
      setState(() => _modelLoaded = true);
      debugPrint("✅ Model loaded successfully");
      debugPrint("✅ Loaded ${_labels.length} labels: $_labels");
    } catch (e) {
      debugPrint("❌ Failed to load model: $e");
      setState(() => _modelLoaded = false);
    }
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    if (kIsWeb) {
      final bytes = await picked.readAsBytes();
      setState(() {
        _webImage = bytes;
        _imageFile = null;
        _predictions = [];
      });
      if (_modelLoaded) _classifyImage(bytes: bytes);
    } else {
      setState(() {
        _imageFile = File(picked.path);
        _webImage = null;
        _predictions = [];
      });
      if (_modelLoaded) _classifyImage(file: File(picked.path));
    }
  }

  Future<void> _classifyImage({File? file, Uint8List? bytes}) async {
    img.Image? image;
    
    if (file != null) {
      final fileBytes = await file.readAsBytes();
      image = img.decodeImage(fileBytes);
    } else if (bytes != null) {
      image = img.decodeImage(bytes);
    }

    if (image == null) return;

    // Resize to model input
    final resized = img.copyResize(image, width: inputWidth, height: inputHeight);

    // Prepare input tensor
    final input = Float32List(inputHeight * inputWidth * 3);
    int idx = 0;

    for (int y = 0; y < inputHeight; y++) {
      for (int x = 0; x < inputWidth; x++) {
        final img.Pixel pixel = resized.getPixel(x, y);
        final int r = pixel.r.toInt();
        final int g = pixel.g.toInt();
        final int b = pixel.b.toInt();
        
        // Normalization [0, 1] RGB
        input[idx++] = r / 255.0; // Red
        input[idx++] = g / 255.0; // Green
        input[idx++] = b / 255.0; // Blue
      }
    }

    // Reshape input
    final inputBuffer = input.reshape([1, inputHeight, inputWidth, 3]);

    // Prepare output
    final outputBuffer = List.filled(_labels.length, 0.0).reshape([1, _labels.length]);

    // Run inference
    _interpreter.run(inputBuffer, outputBuffer);

    // Find top 3 probabilities
    var map = Map<String, double>.fromIterables(_labels, outputBuffer[0]);
    var sortedEntries = map.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    
    setState(() {
      _predictions = sortedEntries.take(3).toList();
    });
  }

  @override
  void dispose() {
    _interpreter.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: UserSession.instance,
      builder: (context, child) {
        final session = UserSession.instance;
        final isDark = session.isDarkMode;

        return Scaffold(
          extendBodyBehindAppBar: true,
          backgroundColor: session.backgroundColor,
          appBar: AppBar(
            title: const Text("Fruit Lens"),
            centerTitle: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
            titleTextStyle: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              shadows: [Shadow(color: Colors.black45, blurRadius: 5, offset: Offset(0, 2))],
            ),
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDark 
                    ? [Colors.grey.shade900, Colors.black]
                    : [session.themeColor, session.themeColor.withOpacity(0.1)],
                stops: const [0.0, 0.6],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  // Image Container
                  Expanded(
                    flex: 4,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 24),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.grey.shade800 : Colors.white,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 15,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (kIsWeb && _webImage != null)
                            Image.memory(_webImage!, fit: BoxFit.contain)
                          else if (!kIsWeb && _imageFile != null)
                            Image.file(_imageFile!, fit: BoxFit.contain)
                          else
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_a_photo_outlined, size: 80, color: isDark ? Colors.grey.shade600 : Colors.grey.shade300),
                                const SizedBox(height: 16),
                                Text(
                                  "Tap camera button below\nto identify a fruit",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: isDark ? Colors.grey.shade500 : Colors.grey.shade400, fontSize: 16),
                                ),
                              ],
                            ),
                          
                          if (!_modelLoaded)
                            Container(
                              color: Colors.black54,
                              child: const Center(
                                child: Text(
                                  "Loading AI Model...",
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 30),
            
                  // Predictions Section
                  Expanded(
                    flex: 4,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.grey.shade900 : Colors.white,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(40),
                          topRight: Radius.circular(40),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 10,
                            offset: const Offset(0, -5),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          if (_predictions.isEmpty) ...[
                            Text(
                              "Ready to Scan",
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.grey.shade300 : Colors.grey.shade800,
                              ),
                            ),
                            const Spacer(),
                          ] else ...[
                            Text(
                              "Analysis Results",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 20),
                            ..._predictions.asMap().entries.map((entry) {
                              int index = entry.key;
                              String label = entry.value.key;
                              double confidence = entry.value.value;
                              bool isTop = index == 0;
            
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          label.toUpperCase(),
                                          style: TextStyle(
                                            fontSize: isTop ? 20 : 16,
                                            fontWeight: isTop ? FontWeight.bold : FontWeight.w500,
                                            color: isTop ? session.themeColor : (isDark ? Colors.grey.shade400 : Colors.grey.shade700),
                                          ),
                                        ),
                                        Text(
                                          "${(confidence * 100).toStringAsFixed(1)}%",
                                          style: TextStyle(
                                            fontSize: isTop ? 20 : 16,
                                            fontWeight: FontWeight.bold,
                                            color: isTop ? session.themeColor : (isDark ? Colors.grey.shade600 : Colors.grey.shade500),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: LinearProgressIndicator(
                                        value: confidence,
                                        minHeight: isTop ? 12 : 8,
                                        backgroundColor: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                                        color: isTop ? session.themeColor : session.themeColor.withOpacity(0.5),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                            const Spacer(),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _pickImage,
            backgroundColor: session.themeColor,
            elevation: 4,
            icon: const Icon(Icons.camera_alt, color: Colors.white),
            label: const Text("CAPTURE A FRUIT", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        );
      }
    );
  }
}

// Extension methods for reshaping
extension Float32ListReshape on Float32List {
  List<List<List<List<double>>>> reshape(List<int> shape) {
    final List<List<List<List<double>>>> result =
        List.generate(shape[0], (_) => List.generate(shape[1], (_) => List.generate(shape[2], (_) => List.filled(shape[3], 0.0))));
    
    int idx = 0;
    for (int b = 0; b < shape[0]; b++) {
      for (int h = 0; h < shape[1]; h++) {
        for (int w = 0; w < shape[2]; w++) {
          for (int c = 0; c < shape[3]; c++) {
            result[b][h][w][c] = this[idx++];
          }
        }
      }
    }
    return result;
  }
}

extension ListDoubleReshape on List<double> {
  List<List<double>> reshape(List<int> shape) {
    final List<List<double>> result = List.generate(shape[0], (_) => List.filled(shape[1], 0.0));
    
    int idx = 0;
    for (int i = 0; i < shape[0]; i++) {
      for (int j = 0; j < shape[1]; j++) {
        result[i][j] = this[idx++];
      }
    }
    return result;
  }
}