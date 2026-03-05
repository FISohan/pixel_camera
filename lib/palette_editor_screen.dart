import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'palette_model.dart';
import 'palette_storage.dart';

class PaletteEditorScreen extends StatefulWidget {
  final CustomPalette? existingPalette;

  const PaletteEditorScreen({super.key, this.existingPalette});

  @override
  State<PaletteEditorScreen> createState() => _PaletteEditorScreenState();
}

class _PaletteEditorScreenState extends State<PaletteEditorScreen> {
  late TextEditingController _nameController;
  late List<Color> _colors;
  int? _editingColorIndex;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.existingPalette?.name ?? 'My Palette',
    );
    _colors =
        widget.existingPalette?.colors.toList() ??
        [
          Colors.black,
          const Color(0xFF1A1A1A),
          const Color(0xFF333333),
          const Color(0xFF4D4D4D),
          const Color(0xFF666666),
          const Color(0xFF999999),
          const Color(0xFFCCCCCC),
          Colors.white,
        ];
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _pickColor(int index) {
    setState(() {
      _editingColorIndex = index;
    });

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Pick Color ${index + 1}'),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: _colors[index],
            onColorChanged: (color) {
              setState(() {
                _colors[index] = color;
              });
            },
            pickerAreaHeightPercent: 0.8,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                _editingColorIndex = null;
              });
              Navigator.of(context).pop();
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<void> _savePalette() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a palette name')),
      );
      return;
    }

    final palette = CustomPalette(
      id:
          widget.existingPalette?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      colors: _colors,
    );

    await PaletteStorage.saveCustomPalette(palette);

    if (mounted) {
      Navigator.of(context).pop(true); // Return true to indicate success
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Create Palette'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _savePalette,
            tooltip: 'Save Palette',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Palette name input
            TextField(
              controller: _nameController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Palette Name',
                labelStyle: TextStyle(color: Colors.white70),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.white30),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.amber),
                ),
              ),
            ),

            const SizedBox(height: 32),

            // Instructions
            const Text(
              'Tap each color to customize (from darkest to lightest):',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),

            const SizedBox(height: 16),

            // Color slots
            ...List.generate(8, (index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  onTap: () => _pickColor(index),
                  child: Container(
                    height: 60,
                    decoration: BoxDecoration(
                      color: _colors[index],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _editingColorIndex == index
                            ? Colors.amber
                            : Colors.white30,
                        width: _editingColorIndex == index ? 3 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 16),
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _colors[index],
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Color ${index + 1}',
                                style: TextStyle(
                                  color: _colors[index].computeLuminance() > 0.5
                                      ? Colors.black
                                      : Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '#${_colors[index].toARGB32().toRadixString(16).substring(2).toUpperCase()}',
                                style: TextStyle(
                                  color: _colors[index].computeLuminance() > 0.5
                                      ? Colors.black54
                                      : Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.edit,
                          color: _colors[index].computeLuminance() > 0.5
                              ? Colors.black54
                              : Colors.white70,
                        ),
                        const SizedBox(width: 16),
                      ],
                    ),
                  ),
                ),
              );
            }),

            const SizedBox(height: 24),

            // Preview gradient
            Container(
              height: 80,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: LinearGradient(
                  colors: _colors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const Center(
                child: Text(
                  'Preview',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
