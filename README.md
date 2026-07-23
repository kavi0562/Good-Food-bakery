# Good Food Bakery

## Project Overview

Good Food Bakery is a Flutter-based mobile application for ordering food from a campus or canteen-style bakery system. The project is designed for two main user groups:

- Students and customers who can browse food items, add products to a cart, place orders, and make payments.
- Admin users who can manage food items, view incoming orders, update order status, and communicate with customers through notifications.

The application combines mobile UI design with Firebase services such as authentication, Firestore, push notifications, and storage. It also integrates online payment support through Razorpay, allowing a realistic end-to-end ordering experience.

This project is a good example of a modern Flutter app that uses stateful screens, service-based architecture, and cloud-backed data persistence. It is suitable for campus food ordering systems, small cafés, or delivery-style applications that need a simple but complete workflow.

---

## What This Application Does

The app provides a complete food ordering experience with the following key functions:

- User registration and login using Firebase Authentication
- Google sign-in support
- Food browsing by category and search text
- Add-to-cart and checkout workflows
- Order placement with payment integration
- Order history and profile management
- Multi-location support for different canteen or branch areas
- Admin panel for managing food data and order processing
- Real-time notifications for admins and students

The system is not only a UI demo. It is built around a real backend data model in Firestore, where orders, foods, settings, and notifications are stored and updated dynamically.

---

## Main Features

### 1. Customer Experience

Customers can:

- Open the app and sign in or create an account
- Choose a location or branch
- Browse food categories such as Pizza, Pastry, Fries, Maggie, Puffs, Sandwich, and Drinks
- Search for food items quickly
- Add items to the cart and view cart totals
- Place an order after entering their name and phone number
- Pay using Razorpay
- Track their previous orders from the My Orders screen
- View their profile and account information

### 2. Admin Experience

Admins can:

- Access a dedicated admin dashboard
- Manage food menu items for each location
- Add, edit, delete, or copy foods between locations
- View incoming orders
- Update order status such as Pending, Preparing, Ready, Completed, or Rejected
- Manage refund status
- Send or receive notifications related to order activity
- Control whether orders are currently being accepted

### 3. Notification System

The app supports push-style notifications through Firebase Cloud Messaging and local notifications. Notifications are triggered for:

- New orders received by admins
- Order status changes such as Preparing or Ready
- Refund completion
- Rejected orders
- General system notifications stored in Firestore

### 4. Location-Based Logic

The application supports multiple locations or branches. Each location can have its own food menu and order flow. The UI and services are designed to work with selected location data so that orders and food listings remain separated by branch.

---

## Technology Stack

The project uses the following main technologies:

- Flutter for mobile app development
- Dart as the programming language
- Firebase Authentication for login and registration
- Cloud Firestore for storing users, orders, foods, settings, and notifications
- Firebase Cloud Messaging for push notifications
- Firebase Storage for media support
- Razorpay Flutter SDK for payment processing
- HTTP package for API-style integration
- Shared preferences and local services for persistence
- Flutter Local Notifications for system notification display

---

## Project Structure

The repository is organized into a standard Flutter application structure with feature-based folders.

### Core Folders

- lib/ - Main application logic and UI
- lib/screens/ - All main screens of the app
- lib/services/ - Business logic and backend integration services
- lib/widgets/ - Reusable UI widgets
- lib/admin/ - Admin section and management screens
- lib/models/ - Data models
- lib/constants/ - App-wide constants and location definitions
- assets/ - Icons and images used by the app
- backend/functions/ - Cloud Functions backend logic
- test/ - Unit and widget tests

### Important Files

- lib/main.dart - App entry point and authentication wrapper
- lib/screens/login_screen.dart - Login and sign-up UI
- lib/screens/home_screen.dart - Main customer food listing screen
- lib/screens/cart_screen.dart - Cart screen for selected food items
- lib/screens/payment_screen.dart - Razorpay checkout and order creation logic
- lib/screens/my_orders_screen.dart - Order history for the customer
- lib/screens/profile_screen.dart - Profile view for the user
- lib/screens/place_selection_screen.dart - Location or branch selection screen
- lib/admin/admin_screen.dart - Admin dashboard and order management panel
- lib/admin/manage_food_screen.dart - Food management features for admins
- lib/services/firestore_service.dart - Order creation and Firestore operations
- lib/services/notification_service.dart - Notifications and real-time updates
- lib/services/order_acceptance_service.dart - Controls order open/closed windows
- lib/services/food_service.dart - Food CRUD operations
- lib/services/location_service.dart - Current location management
- lib/services/cart_service.dart - Cart state management

---

## Application Flow

### 1. App Launch

When the app starts, it initializes Firebase, notification services, and location services. The app then checks whether the current user is authenticated.

- If the user is not logged in, the login screen appears.
- If the user is logged in and is an admin email, the admin dashboard is shown.
- Otherwise, the customer home screen is displayed.

### 2. Login and Role Handling

The app checks the user’s email and routes them to the correct experience:

- Admin emails get access to the admin section.
- Regular users go to the customer screens.

### 3. Customer Ordering Flow

A typical customer journey looks like this:

1. User opens the app and logs in.
2. User selects a location or branch.
3. User browses food items and searches by category.
4. User adds selected items to the cart.
5. User opens the cart and reviews order details.
6. User enters their personal details.
7. User proceeds to payment with Razorpay.
8. On successful payment, the order is stored in Firestore.
9. The user is redirected to the My Orders screen.
10. Admins receive notification about the new order.

### 4. Admin Workflow

An admin can:

1. Open the admin dashboard.
2. View pending orders.
3. Decide to accept, prepare, reject, or complete the order.
4. Send notifications to the student.
5. Update refund status when needed.
6. Manage food items for each location.

---

## Screen-by-Screen Explanation

### Login Screen

The login screen offers authentication options for users. It supports:

- Email and password sign-in
- Email and password registration
- Google login

After authentication, the app checks whether the account belongs to an administrator or regular customer and routes the user accordingly.

### Home Screen

The home screen is the main customer experience screen. It includes:

- A top app bar with location selection
- Search bar for filtering food items
- Category chips or buttons
- A banner carousel
- A list of food cards
- Navigation to cart, orders, and profile

### Cart Screen

The cart screen shows all selected items and the current total. It is designed to allow the customer to review the order before payment.

### Payment Screen

The payment screen collects the customer’s name and phone number and opens Razorpay checkout. Once payment succeeds, the order is saved to the database and the user is redirected to My Orders.

### My Orders Screen

This screen displays all orders placed by the current user. It retrieves order data from Firestore and presents the order status and details.

### Profile Screen

The profile screen shows the user’s information, account-related details, and order history access.

### Place Selection Screen

This screen allows the user to choose their desired location or branch. The selected location is stored in the app and affects which food items and orders are displayed.

### Admin Screen

The admin screen contains the control center for managing the bakery operations. It includes tabs or sections for orders, reports, location-based management, and order acceptance control.

### Manage Food Screen

This screen allows admins to create, update, or delete food items. It also enables an admin to copy food lists between branches or locations.

---

## Core Services

### Firestore Service

The Firestore service is one of the most important parts of this project. It is responsible for:

- Creating new orders
- Generating an order number
- Saving payment and refund information
- Sending admin notifications after order placement
- Ensuring that orders are only accepted during allowed time windows

The order creation logic uses a counter document in Firestore to generate a unique order number for each day. This helps ensure that orders can be tracked easily.

### Notification Service

The notification service integrates with Firebase Cloud Messaging and Flutter local notifications. It provides:

- Admin alerts for new orders
- Student alerts for status changes
- Notification storage in Firestore as a fallback
- Cloud Function-based push delivery

It listens to Firestore collections and triggers notifications based on the app’s events.

### Order Acceptance Service

This service manages whether the app is currently accepting orders. It stores settings in Firestore with fields such as:

- enabled
- startTime
- endTime
- updatedAt

The logic determines whether orders are currently open based on the configured time window.

### Cart Service

The cart service manages the customer’s selected food items. It tracks cart item count and amount so the UI can update correctly while the customer adds or removes items.

### Location Service

The location service stores the currently selected place or branch for the app. It is used across the app so that the correct menu and orders are displayed based on the current location.

### Food Service

The food service handles CRUD operations for food items in Firestore. This service is used by the admin management screen for adding and editing menu content.

---

## Data Model and Firestore Structure

The application stores its main data in Firestore collections. The following collections are central to the app:

### users

Stores user profile information and FCM tokens.

Typical fields include:

- uid
- email
- name
- role
- token
- lastUpdated

### admins

Stores admin-specific user information and tokens.

### foods

Stores all food items that the app displays. Each item includes:

- name
- image
- category
- price
- isVeg
- inStock
- location

### orders

Stores all customer orders. Important fields include:

- studentName
- studentEmail
- phoneNumber
- items
- total
- status
- orderNumber
- paymentId
- paymentStatus
- refundStatus
- location
- createdAt

### settings

Stores configuration for order acceptance windows. This includes:

- enabled
- startTime
- endTime
- updatedAt

### notifications

Stores notification messages that are sent to users or admins.

### counters

Used for generating unique order numbers based on the current date.

---

## Order Lifecycle

Below is the lifecycle of a typical customer order:

1. Customer selects food items and adds them to the cart.
2. Customer proceeds to payment.
3. Razorpay payment is initiated.
4. After successful payment, the app calls the Firestore service to place the order.
5. A unique order number is generated.
6. The order document is created in Firestore with status Pending.
7. Admin users receive a notification about the new order.
8. Admin updates the order state to Preparing, Ready, Completed, or Rejected.
9. Notifications are sent back to the student.
10. Refund status can be updated if an order is rejected.

This model makes the app feel closer to a real production product than a simple mockup.

---

## Authentication and Routing

The app uses Firebase Authentication to manage sign-in state. The main app wrapper listens to the authentication stream and routes users based on their state.

If a user is signed in:

- Admin emails are directed to the admin experience.
- Other users are directed to the customer experience.

If a user is not signed in:

- The app shows the login screen.

This is handled in the app entry file and makes the app feel dynamic and role-aware.

---

## Firebase Configuration

The app uses Firebase for authentication, Firestore, messaging, and storage. Firebase configuration files are included under the project source tree.

To run this project locally, you will need to:

1. Create a Firebase project in the Firebase Console.
2. Enable Authentication.
3. Enable Firestore Database.
4. Enable Cloud Messaging.
5. Enable Storage if required by your app flow.
6. Download the configuration files for Android and iOS.
7. Make sure the Flutter project is connected correctly to Firebase.

The project already contains a Firebase options file in the lib folder, but it may need to be regenerated for your specific dev environment.

---

## Razorpay Integration

Razorpay is used for secure online payments. The payment screen opens the Razorpay checkout flow and passes the order total and user preferences.

When payment succeeds, the app:

- Takes the payment response
- Creates the order in Firestore
- Clears the cart
- Redirects the customer to My Orders

If payment fails, the order is not created. This ensures that only confirmed payments produce real orders.

---

## Required Environment Setup

Before running the app, make sure the following prerequisites are available:

- Flutter SDK installed and configured
- Android Studio or Xcode installed
- An emulator or physical device connected
- Firebase project created
- Razorpay account and key configured

### Required Flutter Version

The project targets Dart and Flutter versions compatible with modern Flutter development. The current configuration uses SDK version 3.11 or newer.

### Environment Variable for Razorpay

The payment screen uses a build-time constant named RAZORPAY_KEY. If you need to override the default key, you can run the app with:

```bash
flutter run --dart-define=RAZORPAY_KEY=your_razorpay_key
```

---

## Setup Instructions

### 1. Clone the Repository

```bash
git clone <repository-url>
cd <project-folder>
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Configure Firebase

- Create a Firebase project.
- Enable the services required by the app.
- Download the Firebase configuration files.
- Ensure your app is registered for Android and iOS.
- Run the FlutterFire configuration command if needed.

### 4. Configure Razorpay

- Create a Razorpay account.
- Get your test or live key.
- Add it to the environment when launching the app.

### 5. Run the Application

```bash
flutter run
```

If you are testing on Android, make sure an emulator is running or a physical device is connected.

---

## Build and Release Notes

To build the app for Android, you can use:

```bash
flutter build apk
```

For iOS release builds, use the appropriate Xcode workflow after configuring signing and provisioning.

Before release, make sure:

- Firebase is configured correctly
- Payment keys are valid
- App icons and branding are set
- Notification permissions are prepared for production
- Admin emails are verified

---

## Important Design Notes

### State Management Style

The app uses Flutter’s built-in widget state and service classes rather than a complex external state management library. This keeps the project simple and easy to understand for a learning-based or MVP-style application.

### Service-Oriented Architecture

The project is divided into services that handle distinct concerns. This makes the code easier to maintain and extend.

### Role-Based Navigation

The app uses email-based role checks to determine whether a user should see the admin panel or the customer interface.

### Location-Aware Content

The app uses selected location state so that the menu and orders are specific to the chosen branch or canteen.

---

## Testing

This project includes basic test structure and widget tests. You can run tests with:

```bash
flutter test
```

To keep the app stable, it is recommended to add more unit tests around:

- payment success flow
- order creation logic
- notification handling
- role-based navigation
- cart calculations

---

## Possible Improvements

Although the app is already functional, there are several improvements that could make it stronger:

- Add a proper backend API instead of relying heavily on direct Firestore operations
- Add stronger validation for user input and order totals
- Improve admin analytics and reporting
- Add order filtering by date, status, and location
- Add image upload support for food items with better storage management
- Add test coverage for payment and order flows
- Add better error handling for network and permission issues
- Add multi-language support if the app is used by a broader audience

---

## Troubleshooting

### Firebase Errors

If Firebase initialization fails, verify that:

- The configuration files are present
- Your app is properly registered in Firebase
- Package dependencies are installed

### Payment Issues

If Razorpay checkout does not work:

- Verify the Razorpay key
- Check whether the environment variable is passed correctly
- Ensure the payment gateway is enabled for your account

### Notifications Not Showing

If notifications are not received:

- Check device permissions
- Confirm Firebase Cloud Messaging is enabled
- Ensure the app has a valid FCM token
- Verify the notification service initialization

### Orders Not Saving

If orders are not created after payment:

- Confirm that Firestore rules allow writes
- Check whether order acceptance settings are blocking orders
- Review the payment success callback in the checkout logic

---

## Summary

Good Food Bakery is a complete Flutter food ordering project with customer ordering features, admin management, online payments, notifications, and location-based logic. It demonstrates how a mobile app can connect a clean user experience with real Firebase-based backend services.

The project is especially useful for learning Flutter app architecture, Firebase integration, role-based navigation, online payment flow, and multi-screen mobile application design.

This README provides a full English overview of the project and its main structure. The app is well-suited for use as a campus food ordering system, canteen ordering tool, or small food delivery application prototype.

---

## License

This project is intended for educational, development, and demonstration purposes. If you are using it in a production environment, make sure you review licensing, Firebase rules, payment gateway setup, and security requirements carefully.
