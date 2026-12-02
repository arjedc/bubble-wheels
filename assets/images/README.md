# Service Images Setup Guide

## Overview
The CarWash app uses **preset service images** instead of user uploads. This provides:
- ✅ Faster performance (local assets, no Firebase Storage)
- ✅ Consistent branding (same images for all instances)
- ✅ Simplified management
- ✅ No storage costs

## Required Images

Place these PNG files in the `assets/images/` directory:

### Vehicle Type Images (400x300px recommended)

| Vehicle Type | Asset Path | Description |
|---|---|---|
| 🏍️ Motorcycle | `assets/images/moto.png` | Motorcycle/bike wash service |
| 🛺 Tricycle | `assets/images/trike.png` | Tricycle cleaning service |
| 🚗 Sedan/Vehicle | `assets/images/car.png` | Standard car/sedan wash |
| 🚐 Van | `assets/images/van.png` | Van/minibus cleaning service |
| 🚚 Truck | `assets/images/truck.png` | Truck washing service |

## How It Works

### For Owners (Adding Services)
1. Navigate to Owner Main Screen → Bottom Tab "My Services"
2. Click "+ Add Service"
3. In the "Service Icon" section, horizontally scroll preset images
4. Tap the image you want to select (shows blue checkmark when selected)
5. Fill in service details and save

### For Customers (Viewing Services)
1. Navigate to Services tab
2. Each service displays its preset image automatically
3. Image type is stored in Firestore as `imageType` (e.g., 'moto', 'car', 'van')

### For Owners (Booking Queue)
1. Owners see the "Bookings" tab at the bottom navigation
2. Status workflow:
   - **Pending**: Shows "Accept" and "Decline" buttons
   - **Accepted**: Shows "Complete & Receive Payment" button
   - **Completed**: Shows "✅ Transaction Completed & Paid" badge
   - Move to bottom of list under "Completed Bookings" section

## Implementation Details

**Firestore Document Structure:**
```
services/
  ├── name: "Standard Sedan Wash"
  ├── price: 25.0
  ├── description: "Professional exterior washing"
  ├── requiresWater: true
  ├── imageType: "car"        ← Stores the preset image type
  └── updatedAt: Timestamp
```

**Code Mapping:**
- File: `lib/constants/service_images.dart`
- Map: `ServiceImages.imageMap` (contains file paths)
- Types: `ServiceImages.types` (list of available types: moto, trike, car, van, truck)
- Labels: `ServiceImages.typeLabels` (user-friendly names)

## Image Format Recommendations
- **Format:** PNG (supports transparency)
- **Size:** 400x300px (landscape)
- **Quality:** Optimized for mobile (no compression artifacts)
- **Content:** Clear, professional photos of vehicles being washed

## Professional Owner Command Center (OwnerMainScreen)

### Three Main Tabs via Bottom Navigation

#### 1. 📋 Bookings Tab (OwnerQueueScreen)
- **Live booking queue** with status indicators
- Color-coded status icons:
  - 🟠 Orange: Pending (waiting for acceptance)
  - 🔵 Blue: Accepted (work in progress)
  - 🟢 Green: Completed (paid)
  - 🔴 Red: Declined
- **Status Workflow:**
  - Pending → Accept/Decline buttons
  - Accepted → "Complete & Receive Payment" button
  - Completed → "✅ Transaction Completed & Paid" badge
- **Business Stats Header:**
  - Today's jobs count
  - Revenue total for the day

#### 2. 🍽️ My Services Tab (MyServicesScreen)
- **Service Management Dashboard**
- Each service card shows:
  - Big professional vehicle image (140px height)
  - Service name and price
  - Water requirement indicator
  - Vehicle type label
  - Edit button for inline editing
- **Add Service Button (FAB)** → Opens AddServiceScreen
- **Real-time updates** via Firestore StreamBuilder

#### 3. 👤 Profile Tab (OwnerProfileScreen)
- **Business Information** section:
  - Business avatar with first letter
  - Business name, phone, email
- **Account Settings:**
  - Edit Profile
  - Notifications settings
  - Help & Support
  - Logout (with confirmation dialog)

## Adding a New Service Type
To add a new service type (e.g., 'bus'):

1. **Add image file:** `assets/images/bus.png`
2. **Update constants file** (`lib/constants/service_images.dart`):
   ```dart
   static const Map<String, String> imageMap = {
     'moto': 'assets/images/moto.png',
     'trike': 'assets/images/trike.png',
     'car': 'assets/images/car.png',
     'van': 'assets/images/van.png',
     'truck': 'assets/images/truck.png',
     'bus': 'assets/images/bus.png',  // NEW
   };
   
   static const List<String> types = ['moto', 'trike', 'car', 'van', 'truck', 'bus'];  // Add 'bus'
   
   static const Map<String, String> typeLabels = {
     'moto': 'Motorcycle',
     'trike': 'Tricycle',
     'car': 'Sedan/Vehicle',
     'van': 'Van',
     'truck': 'Truck',
     'bus': 'Bus',  // NEW
   };
   ```

## File Locations

```
carwash_app/
├── assets/
│   └── images/
│       ├── moto.png
│       ├── trike.png
│       ├── car.png
│       ├── van.png
│       └── truck.png
├── lib/
│   ├── constants/
│   │   └── service_images.dart      ← Centralized image mapping
│   └── screens/
│       ├── owner_main_screen.dart   ← Bottom navigation container
│       ├── owner_queue_screen.dart  ← Bookings/queue management
│       ├── my_services_screen.dart  ← Service menu management
│       ├── owner_profile_screen.dart← Business profile
│       └── add_service_screen.dart  ← Service creation/editing
└── pubspec.yaml                     ← Assets configured here
```

## Troubleshooting

**"Image not found" error?**
- Ensure image files are in `assets/images/` directory with exact names
- Check `pubspec.yaml` has `assets: - assets/images/` section
- Run: `flutter clean` and `flutter pub get`

**Image not displaying?**
- Verify image file exists with exact name (case-sensitive)
- Check `service_images.dart` has correct file path matching your image names
- Try restarting Flutter app: `flutter run`

**Black/error icon showing?**
- Image file might be corrupted
- Try replacing with a different image
- Check console for specific error message using: `flutter logs`

**App crashes on service selection?**
- Ensure all 5 required images exist in `assets/images/`
- Check that image paths in `service_images.dart` match actual filenames exactly
- Verify pubspec.yaml is correctly formatted with assets section

## Deployment Checklist
✅ All 5 PNG images added to `assets/images/`  
✅ `pubspec.yaml` has `assets: - assets/images/` configured  
✅ `flutter clean` executed  
✅ `flutter pub get` executed  
✅ App tested on both iOS and Android  
✅ Image sizes optimized (not > 500KB each)


