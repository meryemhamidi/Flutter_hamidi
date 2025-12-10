import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:tflite_web/tflite_web.dart';

import '../services/user_session.dart';

class FruitScreen extends StatefulWidget {
  const FruitScreen({super.key});

  @override
  State<FruitScreen> createState() => _FruitScreenState();
}

class _FruitScreenState extends State<FruitScreen> {
  Uint8List? _imageBytes;
  List<MapEntry<String, double>> _predictions = [];
  bool _modelLoaded = false;
  bool _initializing = false;
  TFLiteModel? _model;
  List<String> _labels = [];
  final ImagePicker _picker = ImagePicker();

  final int inputHeight = 224;
  final int inputWidth = 224;

  @override
  void initState() {
    super.initState();
    _loadModel();
  }

  Future<void> _loadModel() async {
    if (_initializing || _modelLoaded) return;
    _initializing = true;
    try {
      const cdnBase = 'https://cdn.jsdelivr.net/npm/@tensorflow/tfjs-tflite@0.0.1-alpha.10/dist';
      await TFLiteWeb.initialize(
        tfJsScriptUrl: '$cdnBase/tf-core.js',
        tfBackendScriptUrls: const ['$cdnBase/tf-backend-cpu.js'],
        tfliteScriptUrl: '$cdnBase/tf-tflite.min.js',
      );

      final byteData = await rootBundle.load('assets/models/fruit_model.tflite');
      final modelBytes = byteData.buffer.asUint8List();
      _model = await TFLiteModel.fromMemory(modelBytes);

      final rawLabels = await rootBundle.loadString('assets/models/labels.txt');
      _labels = rawLabels
          .split('\n')
          .where((l) => l.trim().isNotEmpty)
          .map((l) => l.replaceAll(RegExp(r'^\d+\s+'), '').trim())
          .toList();

      if (!mounted) return;
      setState(() {
        _modelLoaded = true;
      });
      debugPrint('✅ Web model loaded (${_labels.length} labels)');
    } catch (e, st) {
      debugPrint('❌ Failed to load web model: $e');
      debugPrint('$st');
      if (mounted) {
        setState(() {
          _modelLoaded = false;
        });
      }
    } finally {
      _initializing = false;
    }
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _imageBytes = bytes;
      _predictions = [];
    });

    if (_modelLoaded) {
      await _classifyImage(bytes);
    }
  }

  Future<void> _classifyImage(Uint8List bytes) async {
    if (_model == null) return;

    final image = img.decodeImage(bytes);
    if (image == null) return;

    final resized = img.copyResize(image, width: inputWidth, height: inputHeight);

    final input = Float32List(inputHeight * inputWidth * 3);
    var idx = 0;

    for (var y = 0; y < inputHeight; y++) {
      for (var x = 0; x < inputWidth; x++) {
        final pixel = resized.getPixel(x, y);
        final r = pixel.r.toInt();
        final g = pixel.g.toInt();
        final b = pixel.b.toInt();

        input[idx++] = r / 255.0;
        input[idx++] = g / 255.0;
        input[idx++] = b / 255.0;
      }
    }

    final inputTensor = createTensor(
      List<double>.from(input),
      shape: [1, inputHeight, inputWidth, 3],
      type: TFLiteDataType.float32,
    );

    try {
      final outputTensor = _model!.predict<Tensor>(inputTensor);
      final raw = await outputTensor.dataAsync();
      final scores = (raw as List)
          .map((e) => (e as num).toDouble())
          .toList(growable: false);
      outputTensor.dispose();

      if (!mounted) return;

      final map = <String, double>{};
      for (var i = 0; i < _labels.length && i < scores.length; i++) {
        map[_labels[i]] = scores[i];
      }
      final sorted = map.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      setState(() {
        _predictions = sorted.take(3).toList();
      });
    } catch (e, st) {
      debugPrint('❌ Web inference failed: $e');
      debugPrint('$st');
    } finally {
      inputTensor.dispose();
    }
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
            title: const Text('Fruit Lens'),
            centerTitle: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
            titleTextStyle: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              shadows: [
                Shadow(
                  color: Colors.black45,
                  blurRadius: 5,
                  offset: Offset(0, 2),
                ),
              ],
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
                  Expanded(
                    flex: 4,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 24),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.grey.shade800 : Colors.white,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 15,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (_imageBytes != null)
                            Image.memory(_imageBytes!, fit: BoxFit.contain)
                          else
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_a_photo_outlined,
                                  size: 80,
                                  color: isDark
                                      ? Colors.grey.shade600
                                      : Colors.grey.shade300,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Tap camera button below\nto identify a fruit',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: isDark
                                        ? Colors.grey.shade500
                                        : Colors.grey.shade400,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          if (!_modelLoaded)
                            Container(
                              color: Colors.black54,
                              child: const Center(
                                child: Text(
                                  'Loading AI Model...',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  Expanded(
                    flex: 4,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 30,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.grey.shade900 : Colors.white,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(40),
                          topRight: Radius.circular(40),
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 10,
                            offset: Offset(0, -5),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          if (_predictions.isEmpty) ...[
                            Text(
                              'Ready to Scan',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? Colors.grey.shade300
                                    : Colors.grey.shade800,
                              ),
                            ),
                            const Spacer(),
                          ] else ...[
                            Text(
                              'Analysis Results',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? Colors.grey.shade400
                                    : Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 20),
                            ..._predictions.asMap().entries.map((entry) {
                              final index = entry.key;
                              final label = entry.value.key;
                              final confidence = entry.value.value;
                              final isTop = index == 0;

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          label.toUpperCase(),
                                          style: TextStyle(
                                            fontSize: isTop ? 20 : 16,
                                            fontWeight: isTop
                                                ? FontWeight.bold
                                                : FontWeight.w500,
                                            color: isTop
                                                ? session.themeColor
                                                : (isDark
                                                    ? Colors.grey.shade400
                                                    : Colors.grey.shade700),
                                          ),
                                        ),
                                        Text(
                                          '${(confidence * 100).toStringAsFixed(1)}%',
                                          style: TextStyle(
                                            fontSize: isTop ? 20 : 16,
                                            fontWeight: FontWeight.bold,
                                            color: isTop
                                                ? session.themeColor
                                                : (isDark
                                                    ? Colors.grey.shade600
                                                    : Colors.grey.shade500),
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
                                        backgroundColor: isDark
                                            ? Colors.grey.shade800
                                            : Colors.grey.shade200,
                                        color: isTop
                                            ? session.themeColor
                                            : session.themeColor
                                                .withOpacity(0.5),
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
            icon: const Icon(
              Icons.camera_alt,
              color: Colors.white,
            ),
            label: const Text(
              'CAPTURE A FRUIT',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerFloat,
        );
      },
    );
  }
}
