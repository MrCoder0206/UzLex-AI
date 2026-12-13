# Application icon

`uzlex_ai_launcher.svg` is the scalable source artwork for the existing Flutter `BrandMark` (book, blue gradient, green accent). `uzlex_ai_launcher.png` is the high-resolution raster export used for repository previews.

Android launcher resources live under `mobile/android/app/src/main/res/`:

- PNG launcher and round-icon assets are provided at mdpi, hdpi, xhdpi, xxhdpi, and xxxhdpi densities.
- Adaptive icon resources are provided for Android 8.0/API 26 and newer.
- `AndroidManifest.xml` references `@mipmap/ic_launcher` and `@mipmap/ic_launcher_round`.

The launcher icon was rebuilt, installed, and visually checked on a Redmi Note 12. No icon-generation package or extra runtime dependency was added.
