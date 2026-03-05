import 'package:flutter/material.dart';

class CustomPalette {
  final String id;
  final String name;
  final List<Color> colors;

  CustomPalette({required this.id, required this.name, required this.colors})
    : assert(colors.length == 8, 'Palette must have exactly 8 colors');

  // Convert to JSON for storage
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'colors': colors.map((c) => c.toARGB32()).toList(),
    };
  }

  // Create from JSON
  factory CustomPalette.fromJson(Map<String, dynamic> json) {
    return CustomPalette(
      id: json['id'] as String,
      name: json['name'] as String,
      colors: (json['colors'] as List).map((c) => Color(c as int)).toList(),
    );
  }

  // Convert to shader-compatible format (normalized RGB values)
  List<List<double>> toShaderColors() {
    return colors.map((color) {
      return [
        (color.r * 255.0).round().clamp(0, 255) / 255.0,
        (color.g * 255.0).round().clamp(0, 255) / 255.0,
        (color.b * 255.0).round().clamp(0, 255) / 255.0,
      ];
    }).toList();
  }

  CustomPalette copyWith({String? id, String? name, List<Color>? colors}) {
    return CustomPalette(
      id: id ?? this.id,
      name: name ?? this.name,
      colors: colors ?? this.colors,
    );
  }
}
