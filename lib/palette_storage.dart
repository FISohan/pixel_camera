import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'palette_model.dart';

class PaletteStorage {
  static const String _key = 'custom_palettes';

  // Save a custom palette
  static Future<void> saveCustomPalette(CustomPalette palette) async {
    final prefs = await SharedPreferences.getInstance();
    final palettes = await loadCustomPalettes();

    // Check if palette with same ID exists, replace it
    palettes.removeWhere((p) => p.id == palette.id);
    palettes.add(palette);

    final jsonList = palettes.map((p) => p.toJson()).toList();
    await prefs.setString(_key, jsonEncode(jsonList));
  }

  // Load all custom palettes
  static Future<List<CustomPalette>> loadCustomPalettes() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_key);

    if (jsonString == null) {
      return [];
    }

    try {
      final jsonList = jsonDecode(jsonString) as List;
      return jsonList
          .map((json) => CustomPalette.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      // If there's an error parsing, return empty list
      return [];
    }
  }

  // Delete a custom palette
  static Future<void> deleteCustomPalette(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final palettes = await loadCustomPalettes();

    palettes.removeWhere((p) => p.id == id);

    final jsonList = palettes.map((p) => p.toJson()).toList();
    await prefs.setString(_key, jsonEncode(jsonList));
  }

  // Clear all custom palettes
  static Future<void> clearAllPalettes() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
