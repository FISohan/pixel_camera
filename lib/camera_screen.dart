import 'dart:io';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_shaders/flutter_shaders.dart';
import 'package:permission_handler/permission_handler.dart';
import 'palette_model.dart';
import 'palette_storage.dart';
import 'palette_editor_screen.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with SingleTickerProviderStateMixin {
  late CameraController _controller;
  late Future<void> _initializeControllerFuture;
  late AnimationController _animationController;

  // Key for capturing the shader canvas
  final GlobalKey _repaintBoundaryKey = GlobalKey();

  // State variables
  int _currentPaletteIndex = 7; // Default palette
  bool _isEffectEnabled = true; // Effect enabled by default
  bool _isCaptureInProgress = false;
  List<CustomPalette> _customPalettes = [];
  CustomPalette? _currentCustomPalette;

  @override
  void initState() {
    super.initState();
    _initializeControllerFuture = _initializeCamera();
    _loadCustomPalettes();

    // Animation controller to trigger rebuilds for camera frames
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();

    _animationController.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
  }

  Future<void> _initializeCamera() async {
    final cameras = await availableCameras();
    final firstCamera = cameras.first;

    _controller = CameraController(firstCamera, ResolutionPreset.high);

    return _controller.initialize();
  }

  Future<void> _loadCustomPalettes() async {
    final palettes = await PaletteStorage.loadCustomPalettes();
    setState(() {
      _customPalettes = palettes;
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _capturePhoto() async {
    if (_isCaptureInProgress) return;

    setState(() {
      _isCaptureInProgress = true;
    });

    try {
      await _initializeControllerFuture;

      // Request storage permission (for Android)
      if (Platform.isAndroid) {
        final status = await Permission.storage.request();
        if (!status.isGranted) {
          // Try requesting photos permission for Android 13+
          final photosStatus = await Permission.photos.request();
          if (!photosStatus.isGranted) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Storage permission denied')),
              );
            }
            return;
          }
        }
      }

      // Capture the shader-processed canvas
      RenderRepaintBoundary boundary =
          _repaintBoundaryKey.currentContext!.findRenderObject()
              as RenderRepaintBoundary;

      // Convert to image
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );

      if (byteData == null) {
        throw Exception('Failed to convert image to bytes');
      }

      Uint8List pngBytes = byteData.buffer.asUint8List();

      // Save to gallery using image_gallery_saver_plus
      final result = await ImageGallerySaverPlus.saveImage(
        pngBytes,
        quality: 100,
        name: 'pixel_camera_${DateTime.now().millisecondsSinceEpoch}',
      );

      if (result['isSuccess'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Photo saved to gallery!'),
              duration: Duration(seconds: 2),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        throw Exception('Failed to save image to gallery');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error capturing photo: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCaptureInProgress = false;
        });
      }
    }
  }

  void _toggleEffect() {
    setState(() {
      _isEffectEnabled = !_isEffectEnabled;
    });
  }

  void _changePalette(int index, {CustomPalette? customPalette}) {
    setState(() {
      _currentPaletteIndex = index;
      _currentCustomPalette = customPalette;
    });
  }

  Future<void> _openPaletteEditor() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (context) => const PaletteEditorScreen()),
    );

    if (result == true) {
      await _loadCustomPalettes();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Custom palette saved!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<void> _deleteCustomPalette(CustomPalette palette) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Palette'),
        content: Text('Delete "${palette.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await PaletteStorage.deleteCustomPalette(palette.id);
      await _loadCustomPalettes();

      // Reset to default palette if deleted palette was selected
      if (_currentCustomPalette?.id == palette.id) {
        setState(() {
          _currentPaletteIndex = 7;
          _currentCustomPalette = null;
        });
      }

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Palette deleted')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Pixel Camera'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          // Effect toggle button
          IconButton(
            icon: Icon(
              _isEffectEnabled
                  ? Icons.auto_awesome
                  : Icons.auto_awesome_outlined,
              color: _isEffectEnabled ? Colors.amber : Colors.white,
            ),
            onPressed: _toggleEffect,
            tooltip: _isEffectEnabled ? 'Disable Effect' : 'Enable Effect',
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: _initializeControllerFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            return Column(
              children: [
                // Camera preview with shader (wrapped in RepaintBoundary for capture)
                Expanded(
                  child: RepaintBoundary(
                    key: _repaintBoundaryKey,
                    child: ShaderBuilder(assetKey: 'shaders/camera_effect.frag', (
                      context,
                      shader,
                      child,
                    ) {
                      return AnimatedSampler((image, size, canvas) {
                        // Get the palette colors to use
                        final paletteColors = _getPaletteColorsForShader();

                        // Set uniforms in order: uSize (2), uEffectEnabled (1), uPaletteColors (24)
                        shader.setFloat(0, size.width);
                        shader.setFloat(1, size.height);
                        shader.setFloat(2, _isEffectEnabled ? 1.0 : 0.0);

                        // Set all 24 palette color values (8 colors * 3 RGB components)
                        for (int i = 0; i < 24; i++) {
                          shader.setFloat(3 + i, paletteColors[i]);
                        }

                        shader.setImageSampler(0, image);

                        canvas.drawRect(
                          Offset.zero & size,
                          Paint()..shader = shader,
                        );
                      }, child: CameraPreview(_controller));
                    }),
                  ),
                ),

                // Palette selector
                if (_isEffectEnabled)
                  Container(
                    height: 80,
                    color: Colors.black87,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 12,
                      ),
                      itemCount:
                          11 +
                          _customPalettes.length +
                          1, // Built-in + custom + add button
                      itemBuilder: (context, index) {
                        // Add new palette button
                        if (index == 11 + _customPalettes.length) {
                          return GestureDetector(
                            onTap: _openPaletteEditor,
                            child: Container(
                              width: 56,
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: Colors.white30,
                                  width: 1,
                                ),
                                borderRadius: BorderRadius.circular(8),
                                color: Colors.white10,
                              ),
                              child: const Icon(
                                Icons.add,
                                color: Colors.white,
                                size: 32,
                              ),
                            ),
                          );
                        }

                        // Built-in palettes
                        if (index < 11) {
                          final isSelected =
                              index == _currentPaletteIndex &&
                              _currentCustomPalette == null;
                          return GestureDetector(
                            onTap: () => _changePalette(index),
                            child: Container(
                              width: 56,
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: isSelected
                                      ? Colors.amber
                                      : Colors.white30,
                                  width: isSelected ? 3 : 1,
                                ),
                                borderRadius: BorderRadius.circular(8),
                                gradient: _getPaletteGradient(index),
                              ),
                              child: Center(
                                child: Text(
                                  '${index + 1}',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    fontSize: isSelected ? 18 : 14,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }

                        // Custom palettes
                        final customIndex = index - 11;
                        final palette = _customPalettes[customIndex];
                        final isSelected =
                            _currentCustomPalette?.id == palette.id;

                        return GestureDetector(
                          onTap: () => _changePalette(
                            11 + customIndex,
                            customPalette: palette,
                          ),
                          onLongPress: () => _deleteCustomPalette(palette),
                          child: Container(
                            width: 56,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: isSelected
                                    ? Colors.amber
                                    : Colors.white30,
                                width: isSelected ? 3 : 1,
                              ),
                              borderRadius: BorderRadius.circular(8),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: palette.colors,
                              ),
                            ),
                            child: Center(
                              child: Icon(
                                Icons.palette,
                                color: Colors.white,
                                size: isSelected ? 24 : 20,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                // Capture button
                Container(
                  height: 100,
                  color: Colors.black,
                  child: Center(
                    child: GestureDetector(
                      onTap: _isCaptureInProgress ? null : _capturePhoto,
                      child: Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 4),
                          color: _isCaptureInProgress
                              ? Colors.grey
                              : Colors.white.withValues(alpha: 0.3),
                        ),
                        child: _isCaptureInProgress
                            ? const Padding(
                                padding: EdgeInsets.all(16.0),
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.camera_alt,
                                color: Colors.white,
                                size: 32,
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          } else {
            return const Center(child: CircularProgressIndicator());
          }
        },
      ),
    );
  }

  // Helper method to get palette colors for shader
  List<double> _getPaletteColorsForShader() {
    // If using custom palette, return custom colors
    if (_currentCustomPalette != null) {
      final shaderColors = _currentCustomPalette!.toShaderColors();
      final List<double> result = [];
      for (int i = 0; i < 8; i++) {
        result.add(shaderColors[i][0]);
        result.add(shaderColors[i][1]);
        result.add(shaderColors[i][2]);
      }
      return result;
    }

    // Built-in palettes (8 colors each, RGB values 0.0-1.0)
    final List<List<List<double>>> builtInPalettes = [
      // Palette 0 - Ocean Blue
      [
        [0.02, 0.03, 0.05],
        [0.00, 0.08, 0.15],
        [0.00, 0.18, 0.30],
        [0.00, 0.35, 0.45],
        [0.10, 0.55, 0.60],
        [0.30, 0.75, 0.80],
        [0.60, 0.90, 0.95],
        [0.90, 1.00, 1.00],
      ],
      // Palette 1 - Forest Green
      [
        [0.02, 0.06, 0.02],
        [0.08, 0.18, 0.08],
        [0.15, 0.30, 0.15],
        [0.25, 0.45, 0.25],
        [0.40, 0.60, 0.35],
        [0.55, 0.75, 0.45],
        [0.70, 0.90, 0.60],
        [0.85, 1.00, 0.75],
      ],
      // Palette 2 - Gray-Blue
      [
        [0.02, 0.03, 0.06],
        [0.06, 0.08, 0.14],
        [0.12, 0.16, 0.25],
        [0.20, 0.26, 0.38],
        [0.32, 0.40, 0.52],
        [0.50, 0.58, 0.68],
        [0.72, 0.78, 0.85],
        [0.92, 0.95, 1.00],
      ],
      // Palette 3 - Cyan
      [
        [0.00, 0.02, 0.04],
        [0.05, 0.12, 0.20],
        [0.10, 0.25, 0.40],
        [0.20, 0.45, 0.60],
        [0.35, 0.65, 0.80],
        [0.55, 0.80, 0.90],
        [0.75, 0.92, 0.97],
        [0.95, 1.00, 1.00],
      ],
      // Palette 4 - Lime
      [
        [0.00, 0.03, 0.00],
        [0.00, 0.08, 0.00],
        [0.00, 0.15, 0.05],
        [0.00, 0.30, 0.10],
        [0.10, 0.45, 0.15],
        [0.25, 0.65, 0.30],
        [0.50, 0.85, 0.55],
        [0.80, 1.00, 0.85],
      ],
      // Palette 5 - Red
      [
        [0.05, 0.00, 0.00],
        [0.12, 0.02, 0.02],
        [0.22, 0.04, 0.04],
        [0.35, 0.08, 0.08],
        [0.50, 0.15, 0.15],
        [0.70, 0.25, 0.25],
        [0.88, 0.40, 0.40],
        [1.00, 0.60, 0.60],
      ],
      // Palette 6 - Pink
      [
        [0.08, 0.02, 0.02],
        [0.18, 0.05, 0.05],
        [0.30, 0.10, 0.10],
        [0.45, 0.18, 0.18],
        [0.60, 0.30, 0.30],
        [0.75, 0.45, 0.45],
        [0.88, 0.65, 0.65],
        [1.00, 0.85, 0.85],
      ],
      // Palette 7 - Fire
      [
        [0.05, 0.00, 0.10],
        [0.18, 0.00, 0.12],
        [0.35, 0.02, 0.08],
        [0.55, 0.08, 0.05],
        [0.75, 0.20, 0.05],
        [0.90, 0.40, 0.10],
        [1.00, 0.65, 0.30],
        [1.00, 0.90, 0.70],
      ],
      // Palette 8 - Purple-Cyan
      [
        [0.05, 0.00, 0.08],
        [0.12, 0.00, 0.18],
        [0.05, 0.05, 0.30],
        [0.00, 0.20, 0.45],
        [0.00, 0.40, 0.55],
        [0.20, 0.65, 0.70],
        [0.55, 0.85, 0.90],
        [0.90, 1.00, 1.00],
      ],
      // Palette 9 - Ocean
      [
        [0.00, 0.05, 0.10],
        [0.00, 0.15, 0.25],
        [0.00, 0.30, 0.35],
        [0.10, 0.45, 0.35],
        [0.25, 0.60, 0.30],
        [0.45, 0.75, 0.35],
        [0.70, 0.85, 0.50],
        [0.95, 1.00, 0.80],
      ],
      // Palette 10 - Warm
      [
        [0.05, 0.08, 0.15],
        [0.15, 0.10, 0.25],
        [0.30, 0.12, 0.35],
        [0.45, 0.15, 0.30],
        [0.60, 0.25, 0.25],
        [0.75, 0.45, 0.35],
        [0.88, 0.65, 0.55],
        [0.97, 0.90, 0.80],
      ],
    ];

    // Get the selected built-in palette
    final paletteIndex = _currentPaletteIndex.clamp(0, 10);
    final palette = builtInPalettes[paletteIndex];

    // Flatten to list of 24 floats
    final List<double> result = [];
    for (int i = 0; i < 8; i++) {
      result.add(palette[i][0]);
      result.add(palette[i][1]);
      result.add(palette[i][2]);
    }
    return result;
  }

  // Helper method to create gradient for palette preview
  LinearGradient _getPaletteGradient(int index) {
    // Define representative colors for each palette
    final List<List<Color>> paletteColors = [
      [
        const Color(0xFF050813),
        const Color(0xFF00182D),
        const Color(0xFFE6FFFF),
      ], // Palette 0 - Blue
      [
        const Color(0xFF050F05),
        const Color(0xFF142E14),
        const Color(0xFFD9FFBF),
      ], // Palette 1 - Green
      [
        const Color(0xFF05060F),
        const Color(0xFF334052),
        const Color(0xFFEBF2FF),
      ], // Palette 2 - Gray-Blue
      [
        const Color(0xFF000508),
        const Color(0xFF1A4066),
        const Color(0xFFF2FFFF),
      ], // Palette 3 - Cyan
      [
        const Color(0xFF000800),
        const Color(0xFF004D19),
        const Color(0xFFCCFFD9),
      ], // Palette 4 - Lime
      [
        const Color(0xFF0D0000),
        const Color(0xFF801A1A),
        const Color(0xFFFF9999),
      ], // Palette 5 - Red
      [
        const Color(0xFF150505),
        const Color(0xFF991A1A),
        const Color(0xFFFFD9D9),
      ], // Palette 6 - Pink
      [
        const Color(0xFF0D001A),
        const Color(0xFF8C140D),
        const Color(0xFFFFE6B3),
      ], // Palette 7 - Fire
      [
        const Color(0xFF0D0014),
        const Color(0xFF003373),
        const Color(0xFFE6FFFF),
      ], // Palette 8 - Purple-Cyan
      [
        const Color(0xFF000D1A),
        const Color(0xFF409933),
        const Color(0xFFF2FFCC),
      ], // Palette 9 - Ocean
      [
        const Color(0xFF0D1426),
        const Color(0xFF994026),
        const Color(0xFFF7E6CC),
      ], // Palette 10 - Warm
    ];

    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: paletteColors[index],
    );
  }
}
