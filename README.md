# deepgoat_app

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
# DeepGoat Flutter App


This is a simple Flutter Android app to demonstrate the flow: Sign in -> Capture / Pick Image -> Send to model -> Display prediction & generic medicines.


## How to run
1. Ensure Flutter SDK and Android Studio are installed.
2. Create a new project or copy files into a project named `deepgoat_app`.
3. Add the permissions listed in `android/AndroidManifest.xml`.
4. Update `lib/services/api_service.dart` with your model endpoint. If testing with an emulator and your backend runs on the same machine, use `http://10.0.2.2:5000/predict` for Android emulator.
5. Run `flutter pub get`.
6. Run on an Android device or emulator: `flutter run`.


## Backend contract (what the app expects)
Send a `multipart/form-data` POST under field name `file`. The backend should return JSON with this shape:


```
{
"disease": "Fungal Infection",
"confidence": 0.92,
"medicines": ["Generic antifungal 1", "Generic antifungal 2"]
}
```


- `confidence` should be between 0.0 and 1.0.
- `medicines` is a list of strings (generic medicine names). The app will display them as suggestions — always instruct users to consult a vet.


## Notes & next steps
- Improve UI, add state management (Provider/Riverpod) for bigger app.
- Add multiple image upload, image previews, and history storage.
- Add proper authentication backed by your server if required.


---


End of project files. Paste files into your Flutter project's folders and run the app. If you want, I can also generate a minimal Flask server example that accepts the image and returns a mocked prediction so you can test the mobile app locally.
