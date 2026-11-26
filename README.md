# ShopEase — Assignment 1 + Assignment 2 (Flutter)

This project combines the Assignment 1 authentication flow with the Assignment 2 shopping flow.

## Included screens and features

- Splash screen with session check
- Login and Sign Up forms
- Product list in a two-column grid, search and category filters
- Product detail page with stock information and quantity selector
- Add to cart; repeated additions merge into the same product row
- Cart quantity controls, remove action, subtotal and delivery calculation
- Checkout address form, Pakistani mobile-number validation and Cash on Delivery
- Order placement and cart clearing
- Navy/orange ShopEase styling
- Local demo mode for immediate testing in a browser
- Optional Firebase Authentication and Cloud Firestore integration

## Important: local demo mode vs Firebase mode

The project is configured to run immediately in **local demo mode**. Demo users, cart and orders are stored locally in browser preferences. Demo mode does not create real Firebase users, Firestore cart documents or Firestore orders.

To use your actual Firebase project:
1. Open `lib/main.dart` and set `const bool useFirebase = true;`.
2. Install FlutterFire CLI and configure your Firebase project:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Run this from the project root. It generates/replaces `lib/firebase_options.dart`.
3. In Firebase Console, enable **Authentication → Email/Password**.
4. Create a **Cloud Firestore** database.
5. Add at least 8 documents to the `products` collection with exactly these fields:
   - `title` (string)
   - `description` (string)
   - `category` (string)
   - `price` (number)
   - `stock` (number)
   - `imageUrl` (string; direct image URL)
6. Publish the following Firestore rules (review and adapt them for your project before production):
   ```text
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       match /users/{uid} {
         allow read, write: if request.auth != null && request.auth.uid == uid;
       }
       match /products/{id} {
         allow read: if request.auth != null;
         allow write: if false;
       }
       match /carts/{uid}/items/{itemId} {
         allow read, write: if request.auth != null && request.auth.uid == uid;
       }
       match /orders/{orderId} {
         allow create: if request.auth != null
                       && request.resource.data.userId == request.auth.uid;
         allow read: if request.auth != null
                     && resource.data.userId == request.auth.uid;
       }
     }
   }
   ```
7. Run `flutter pub get` again, then run the app.

Note: the rules above mirror the assignment handout. For a real store, add stronger server-side validation for product prices, stock and order contents; client-side rules alone are not sufficient for production commerce.

## Run on Flutter Web using Android Studio (Windows)

### 1. Install/check Flutter and Chrome
- Install Flutter SDK and add `...\flutter\bin` to Windows PATH.
- Install Google Chrome.
- In PowerShell, run:
  ```powershell
  flutter doctor
  flutter devices
  ```
- If web is disabled:
  ```powershell
  flutter config --enable-web
  ```

### 2. Open the project
- Extract `ShopEase_Assignment2_Flutter.zip`.
- In Android Studio choose **File → Open**.
- Select the extracted `shopease_assignment2` folder (the folder containing `pubspec.yaml`).
- Wait for indexing to finish.

### 3. Generate the Android/Web platform folders
This ZIP contains the complete app source and web entry point. On first setup, open Android Studio's **Terminal** in the folder containing `pubspec.yaml` and run:
```powershell
flutter create . --platforms=android,web
```
This creates the standard Android Studio and Flutter Web project scaffolding while keeping the ShopEase Dart source.

### 4. Get packages
Run:
```powershell
flutter pub get
```

### 5. Run in Chrome on localhost
In Android Studio device selector, choose **Chrome (web)** if available.
Then click the green Run button.

Or use Terminal:
```powershell
flutter run -d chrome
```
Flutter starts a local development server and opens the app in Chrome. The address is usually `http://localhost:<port>`; use the exact address printed in the terminal.

### 6. If Chrome is not listed
Run:
```powershell
flutter devices
flutter config --enable-web
flutter doctor
```
Restart Android Studio after enabling web. Confirm Chrome is installed and detected.

### 7. Useful commands
```powershell
flutter clean
flutter pub get
flutter run -d chrome
```

## Assignment 2 branch and commits

The manual asks you to continue the same repository, create branch `assignment-2`, and make at least these five commits with the exact messages:

1. `chore(products): add product model, Glide and Firestore rules`
2. `feat(products): show product list from Firestore`
3. `feat(detail): add product detail with add to cart`
4. `feat(cart): add cart with quantities and totals`
5. `feat(checkout): add checkout and place order`

Do not commit all work as one commit if your instructor is grading the required staged history. Use the manual's five-step sequence and ensure the app builds at each step.

## Sample products

Local demo mode includes eight sample products from the assignment handout. Firebase mode reads the products from your Firestore `products` collection.

## Notes

- This is a Flutter project. Android Studio is used as the IDE and Flutter Web is served locally by Flutter's development server.
- The code is prepared for web testing. Real Firebase web use requires Firebase project configuration.
- External product images require an internet connection. If an image host blocks a request, the app displays a fallback image tile.
