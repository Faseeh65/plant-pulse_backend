# Plant Pulse - Complete Technology Stack for Viva

## 1. Project Overview

Plant Pulse is an AI-powered mobile application designed to help farmers identify plant and rice crop diseases from images. The app combines a Flutter mobile frontend, a FastAPI backend, deep learning inference models, Supabase cloud services, local offline storage, weather data, and notification features.

The main goal of the system is to make disease detection easier, faster, and more accessible for farmers by allowing them to capture or upload a plant image and receive a disease prediction, treatment guidance, history tracking, and reminders.

## 2. High-Level Architecture

The project is divided into two main parts:

1. Flutter Mobile Frontend
   - User interface
   - Camera/image picker
   - Authentication
   - Scan history
   - Weather display
   - Local offline database
   - Notifications and reminders
   - Communication with backend APIs

2. FastAPI Backend
   - AI model inference
   - Treatment recommendation API
   - Supabase REST integration
   - Scan history APIs
   - Reminder APIs
   - User profile sync APIs
   - Health check endpoint

Basic flow:

```text
User -> Flutter App -> FastAPI Backend -> AI Model
                    -> Supabase Database / Storage
                    -> OpenWeather API
                    -> Local SQLite Cache
```

## 3. Frontend Technology Stack

### Framework

The frontend is built with Flutter using the Dart programming language.

Flutter was selected because it allows building cross-platform mobile applications with a single codebase. The project mainly targets Android for Play Store deployment, but the structure also includes support folders such as `ios/`, `web/`, and `windows/`.

### Language

- Dart

### Main Frontend Folder

```text
lib/
```

Important frontend folders:

```text
lib/screens/      -> UI screens
lib/services/     -> API, auth, database, weather, notification services
lib/models/       -> Data models
lib/providers/    -> State management
lib/widgets/      -> Reusable UI widgets
lib/config/       -> API configuration
lib/utils/        -> Theme, constants, helper logic
lib/l10n/         -> Localization files
```

### State Management

The app uses the Provider package for state management.

Used providers include:

- Locale provider
- Theme provider
- Weather provider
- Map provider

Provider helps keep UI and app state separated, making the project easier to maintain.

### UI and Design Libraries

The app uses:

- `google_fonts` for typography
- `lottie` for animations
- `font_awesome_flutter` for icons
- `animations` for UI transitions
- `fl_chart` for statistics and chart visualization
- `flutter_map` and `latlong2` for map/location features

### Image and Camera Handling

The app supports image-based scanning using:

- `camera`
- `image_picker`
- `image`
- `permission_handler`

The user can capture or choose an image, then the app sends it to the backend for AI prediction.

### Local Storage and Offline Support

The app uses:

- `sqflite`
- `shared_preferences`
- `path_provider`

Purpose:

- Store scan history locally
- Keep data available offline
- Cache user and scan information
- Sync pending records later when internet is available

### Notifications

The app uses:

- `flutter_local_notifications`
- `timezone`

Purpose:

- Spray/treatment reminders
- Local scheduled alerts
- Reminder completion workflow

The app uses inexact notification scheduling to avoid high-risk exact alarm permissions on Android.

### Location and Weather

The app uses:

- `geolocator`
- `OpenWeather API`
- `http`

Purpose:

- Get user location
- Fetch weather data
- Show weather-related farming context

The weather API key is configured securely using Dart compile-time environment variables.

## 4. Backend Technology Stack

### Framework

The backend is built with FastAPI in Python.

FastAPI was selected because it is fast, modern, lightweight, and well-suited for machine learning APIs. It also provides automatic API documentation and strong request validation with Pydantic.

### Language

- Python

### Main Backend Folder

```text
backend/
```

Important backend files:

```text
backend/main.py              -> Main FastAPI application and API routes
backend/inference_server.py  -> AI inference engine logic
backend/requirements.txt     -> Python dependencies
backend/Dockerfile           -> Deployment container config
backend/AI_Model/            -> AI model files and class mapping
```

### Backend Dependencies

Main backend packages:

- `fastapi`
- `uvicorn`
- `pydantic`
- `python-multipart`
- `python-dotenv`
- `requests`
- `numpy`
- `Pillow`
- `opencv-python-headless`
- `tensorflow-cpu`
- `torch`
- `torchvision`
- `timm`

### Backend API Endpoints

The backend exposes these major endpoints:

```text
GET  /                 -> Root API status
GET  /health           -> Health check for backend, AI engines, and database
POST /predict          -> Rice disease prediction
POST /identify         -> Plant identification using ConvNeXt-Tiny model
GET  /treatment/{id}   -> Treatment recommendation
POST /history/save     -> Save scan history
GET  /history/{user}   -> Fetch user scan history
GET  /reminders        -> Fetch reminders
POST /reminders        -> Create reminder
PATCH /reminders/{id}/complete -> Mark reminder complete
GET  /stats            -> Fetch user scan statistics
GET  /profile/{user}   -> Fetch user profile
POST /profile/sync     -> Sync user profile
```

### API Communication

The Flutter app communicates with the backend using HTTP requests through the `http` package.

The backend base URL is configured in:

```text
lib/config/api_config.dart
```

Current backend URL:

```text
https://faseeh65-plantpulse-backend-v2.hf.space
```

## 5. AI and Machine Learning Stack

The project uses AI models for plant and rice disease detection.

### Rice Disease Detection

The backend includes a rice disease classification pipeline using a TFLite model:

```text
backend/AI_Model/model_v2.tflite
```

Rice classes include:

- bacterial leaf blight
- brown spot
- healthy
- leaf blast
- leaf scald
- narrow brown spot
- not rice

### Plant Identification

The project also includes a PyTorch-based plant identification model:

```text
backend/AI_Model/plant_identification_model_Convnext_tiny.pth
```

The model architecture is based on ConvNeXt-Tiny and is loaded through PyTorch and `timm`.

Supporting class mapping files:

```text
backend/AI_Model/plant_identification_class_indices.json
backend/AI_Model/Plant_Identification_Model_casual_rule.json
```

### AI Inference Flow

```text
Image Upload
-> Backend receives image as multipart file
-> Image is preprocessed
-> Model performs prediction
-> Backend returns class name, confidence, and recommendation data
-> Flutter displays result to user
```

## 6. Supabase Usage

Supabase is used as the cloud backend service for user and data management.

### Supabase Features Used

- Authentication
- Database tables
- Storage for scan images
- REST API access from FastAPI backend
- Client SDK access from Flutter

### Authentication

Flutter uses:

```text
supabase_flutter
```

Authentication functions include:

- Sign up
- Login
- Logout
- Auth state tracking

Auth service file:

```text
lib/services/auth_service.dart
```

### Supabase Database

The app stores and reads data such as:

- User profiles
- Scan history
- Disease information
- Crop information
- Pests/causal factors
- Reminder data
- Statistics

Database-related service file:

```text
lib/services/database_service.dart
```

### Supabase Storage

Supabase storage is used for uploaded scan images.

Storage-related service file:

```text
lib/services/storage_service.dart
```

### Backend Supabase Integration

The FastAPI backend also connects to Supabase using REST calls. It uses environment variables:

```text
SUPABASE_URL
SUPABASE_SERVICE_ROLE_KEY
SUPABASE_ANON_KEY
```

This allows the backend to save history, fetch user data, update reminders, and sync profiles.

## 7. External APIs

### OpenWeather API

The app uses OpenWeather API for weather information.

Purpose:

- Show current weather
- Support farming context
- Use location-based weather data

Weather service file:

```text
lib/services/weather_service.dart
```

The API key is supplied through:

```text
OPENWEATHER_API_KEY
```

## 8. Deployment Stack

### Backend Deployment

The backend is deployed on Hugging Face Spaces.

Reason for using Hugging Face Spaces:

- Suitable for AI/ML APIs
- Supports Python backend deployment
- Can host model files
- Allows environment secrets
- Works well for demonstration and production-style inference hosting

Backend live URL:

```text
https://faseeh65-plantpulse-backend-v2.hf.space
```

### Frontend Deployment Target

The mobile app is prepared for Android Play Store release.

Android project folder:

```text
android/
```

The app is configured with:

- Target SDK 35
- Release signing support
- ProGuard rules file
- Cleartext traffic disabled
- Sensitive keys excluded from bundled assets

## 9. Security and Production Practices

Security-related practices used in the project:

- `.env` is not bundled as a Flutter asset
- Runtime secrets are passed using environment variables
- Backend requires Supabase URL at startup
- Supabase service role key is used only on backend side
- Android cleartext traffic is disabled
- Exact alarm permissions were removed
- Legacy storage permission is limited with `maxSdkVersion`
- Upload keystore information is kept out of source control
- Large AI model file is handled using Git LFS

## 10. Important Files for Viva Explanation

```text
pubspec.yaml
```

Defines Flutter dependencies, assets, app version, and launcher icon setup.

```text
lib/main.dart
```

Initializes the Flutter app, Supabase, environment configuration, providers, and app startup.

```text
lib/config/api_config.dart
```

Stores backend API URL and endpoint builders.

```text
lib/services/api_service.dart
```

Handles communication between Flutter and FastAPI backend.

```text
lib/services/auth_service.dart
```

Handles Supabase authentication.

```text
lib/services/database_service.dart
```

Handles Supabase database, local cache, and sync logic.

```text
backend/main.py
```

Defines FastAPI app, routes, Supabase REST integration, treatment APIs, history APIs, reminders, stats, and profiles.

```text
backend/inference_server.py
```

Loads AI models and performs image inference.

```text
backend/AI_Model/
```

Contains AI model files, class mappings, and rule files.

## 11. Why This Stack Was Chosen

Flutter was chosen because it provides fast mobile development, strong UI support, and Android Play Store compatibility.

FastAPI was chosen because it is lightweight, fast, and very suitable for AI model APIs.

Supabase was chosen because it provides authentication, database, and storage in one platform.

PyTorch, TensorFlow Lite, and timm were chosen because the project requires deep learning model inference for image classification.

SQLite was chosen for local offline storage so farmers can still keep scan records even when internet is unavailable.

Hugging Face Spaces was chosen because it is suitable for hosting AI models and Python inference APIs.

## 12. Viva Explanation Script

In my project, the frontend is built using Flutter and Dart. It provides the user interface, camera scanning, image upload, weather information, reminders, scan history, authentication, and local offline storage. The app communicates with a FastAPI backend using REST APIs.

The backend is built in Python using FastAPI. It receives image files from the mobile app, preprocesses them, runs AI model inference, and returns the predicted disease or plant result with confidence and treatment guidance.

For AI, the system uses a rice disease classification model and a ConvNeXt-Tiny PyTorch model for plant identification. The model files are stored inside the backend `AI_Model` folder and loaded by the inference engine.

Supabase is used for authentication, database storage, and image storage. Flutter uses the Supabase client for login/signup, while the backend uses Supabase REST APIs for history, profile, reminders, and statistics.

The backend is deployed on Hugging Face Spaces, and the Flutter app is prepared for Android Play Store deployment. The app uses secure environment variables for API keys and does not package sensitive `.env` files in the release build.

## 13. Common Viva Questions and Answers

### Q1. What is the frontend technology?

The frontend is built using Flutter and Dart. Flutter allows building a modern mobile app with a single codebase.

### Q2. What is the backend technology?

The backend is built using FastAPI in Python. It handles AI inference, treatment APIs, scan history, reminders, statistics, and profile synchronization.

### Q3. Which database is used?

Supabase PostgreSQL is used as the cloud database. The app also uses local SQLite through `sqflite` for offline scan history.

### Q4. How does the AI prediction work?

The user uploads or captures an image. The Flutter app sends the image to FastAPI. The backend preprocesses the image, passes it to the AI model, gets the prediction, and returns the disease class and confidence score.

### Q5. Why did you use Supabase?

Supabase provides authentication, PostgreSQL database, file storage, and REST APIs. It reduced backend complexity and made user data management easier.

### Q6. Why did you use FastAPI?

FastAPI is fast, lightweight, and ideal for Python-based AI APIs. It supports file uploads, JSON responses, and clean route structure.

### Q7. How is offline support handled?

The app saves scan records locally using SQLite. If the internet is not available, records remain local and can be synced later when connectivity returns.

### Q8. Where is the backend deployed?

The backend is deployed on Hugging Face Spaces at `https://faseeh65-plantpulse-backend-v2.hf.space`.

### Q9. How are API keys protected?

Sensitive keys are not bundled in Flutter assets. They are passed through environment variables or Dart defines during release builds. Backend secrets are stored in deployment environment variables.

### Q10. Is the app ready for Play Store?

The codebase is prepared for Play Store release, but final release steps still require creating an upload keystore, building the signed `.aab`, and completing Play Console forms such as privacy policy and Data Safety.

## 14. Short Summary

Plant Pulse uses Flutter for the mobile frontend, FastAPI for the Python backend, Supabase for authentication/database/storage, Hugging Face Spaces for AI backend deployment, PyTorch/TensorFlow Lite for ML inference, SQLite for offline storage, OpenWeather API for weather data, and Android release tooling for Play Store preparation.

