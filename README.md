# Pixel Camera

A retro-style camera application built with Flutter, applying minimal 8-bit or pixel art style effects to the live camera feed using custom fragment shaders.

## Features
- **Live Camera Shaders:** Applies dynamic pixelation and retro color effects in real-time.
- **Palette Editor:** Easily pick and customize the color palette for the camera effects.
- **Save to Gallery:** Capture and save the stylized images directly to your device's gallery.
- **Custom Shaders:** Employs `flutter_shaders` to render high-performance visual effects.

## Getting Started

### Prerequisites
- Flutter SDK (version ^3.10.1 or higher)
- Android/iOS setup for Flutter development.

### Installation

1. Clone the repository:
   ```bash
   git clone <repository_url>
   ```
2. Navigate to the project directory:
   ```bash
   cd pixel_camera
   ```
3. Install dependencies:
   ```bash
   flutter pub get
   ```
4. Run the app:
   ```bash
   flutter run
   ```

## Dependencies
- `camera`: For accessing the device's camera.
- `flutter_shaders`: For compiling and applying custom GLSL fragment shaders.
- `flutter_colorpicker`: For selecting colors in the palette editor.
- `image_gallery_saver_plus`: For saving images securely to the photo gallery.
- `shared_preferences`/`path_provider`/`permission_handler`: For local storage and permissions.

## License
MIT
