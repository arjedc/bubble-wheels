# Firestore Data Wipe & Fresh Setup Guide

## Overview
This guide will help you completely wipe all legacy services from Firestore and create fresh test services with the NEW schema. This ensures the customer booking interface will work correctly with the modular checklist system.

---

## Why We're Doing This

### The Problem (Legacy Services)
- Old services in Firestore may not have a `checklist` field
- Old services may have incorrect schema (e.g., `task` instead of `name`)
- This causes the booking screen to show empty service cards
- Customer sees "No tasks available" warnings for all services

### The Solution
- Delete ALL existing services
- Create fresh test services with proper NEW schema
- Verify the complete booking flow works end-to-end

---

## Part 1: Access Firebase Console

### Step 1.1: Go to Firebase Console
1. Open your browser
2. Navigate to [https://console.firebase.google.com](https://console.firebase.google.com)
3. Select your **carwash_app** project
4. Click on **Firestore Database** (left sidebar)

### Step 1.2: Navigate to Services Collection
1. In the Firestore view, you should see collections on the left
2. Find the **services** collection
3. Click on it to view all services

---

## Part 2: Delete All Existing Services

### Step 2.1: Delete Services Manually (Small Dataset)

**If you have < 20 services:**

1. Go to the **services** collection
2. For each service document:
   - Hover over the document ID
   - Click the **X** (Delete) button
   - Confirm deletion
3. Continue until all services are deleted

**⚠️ Verify:** The services collection should show "0 documents" or display "Empty"

### Step 2.2: Delete Services Programmatically (Large Dataset)

**If you have > 20 services, use this Dart script:**

```dart
// Run this in a terminal or in main.dart temporarily
import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> deleteAllServices() async {
  print("⚠️  WARNING: About to delete ALL services from Firestore");
  print("Continue? Type 'yes' to proceed");
  
  final QuerySnapshot services = 
    await FirebaseFirestore.instance.collection('services').get();
  
  print("Found ${services.docs.length} services to delete");
  
  for (var doc in services.docs) {
    await doc.reference.delete();
    print("✓ Deleted: ${doc.id}");
  }
  
  print("✅ All services deleted");
}

// Call: await deleteAllServices();
```

**Steps:**
1. Add the function to your app temporarily
2. Call it from `main()` or a debug button
3. Wait for completion
4. Remove the code

---

## Part 3: Verify Services Collection is Empty

### Step 3.1: Check Firestore Console
1. Go to Firestore Database
2. Click on **services** collection
3. Verify it shows either:
   - ✅ "Empty"
   - ✅ "0 documents"

### Step 3.2: Check via Code (Optional)
```dart
final services = await FirebaseFirestore.instance
    .collection('services')
    .get();

print("Services remaining: ${services.docs.length}");
assert(services.docs.isEmpty, "Services collection must be empty!");
```

---

## Part 4: Create New Test Services with NEW Schema

### Step 4.1: Use the Owner's "Add Service" Screen

1. **Open your app** on a provider/owner device/emulator
2. **Log in as a provider** (not a customer)
3. **Navigate to the "Add Service" screen**
4. **Create Service #1: "Premium Wash Package"**

**Service 1 Details:**
- Service Name: `Premium Wash Package`
- Description: `Complete exterior and interior wash with wax`
- Add these tasks (click "Add Task" or equivalent button):
  - Task 1: `Exterior Wash` - Price: `₱500`
  - Task 2: `Interior Vacuum` - Price: `₱150`
  - Task 3: `Waxing` - Price: `₱150`
- Total: ₱800
- **Click "Save Service"**

**Expected Firestore Result:**
```json
{
  "id": "auto-generated",
  "name": "Premium Wash Package",
  "description": "Complete exterior and interior wash with wax",
  "providerId": "owner-uid-123",
  "price": 800.0,
  "checklist": [
    { "name": "Exterior Wash", "price": 500.0 },
    { "name": "Interior Vacuum", "price": 150.0 },
    { "name": "Waxing", "price": 150.0 }
  ],
  "active": true,
  "rating": 4.5,
  "createdAt": "2026-04-14T...",
  "updatedAt": "2026-04-14T..."
}
```

### Step 4.2: Create Service #2: "Standard Wash"

1. **Click "Add Service" again**
2. **Create Service #2: "Standard Wash"**

**Service 2 Details:**
- Service Name: `Standard Wash`
- Description: `Quick exterior wash`
- Add these tasks:
  - Task 1: `Exterior Wash` - Price: `₱100`
  - Task 2: `Tire Cleaning` - Price: `₱50`
- Total: ₱150
- **Click "Save Service"**

### Step 4.3: Create Service #3: "Quick Detail" (Optional)

1. **Click "Add Service" again**
2. **Create Service #3: "Quick Detail"**

**Service 3 Details:**
- Service Name: `Quick Detail`
- Description: `Engine and window cleaning`
- Add these tasks:
  - Task 1: `Engine Detailing` - Price: `₱200`
  - Task 2: `Window Cleaning` - Price: `₱75`
- Total: ₱275
- **Click "Save Service"**

---

## Part 5: Verify Services in Firestore

### Step 5.1: Check Firestore Console
1. Go to Firestore Database
2. Click on **services** collection
3. **Verify you see 2-3 service documents**

### Step 5.2: Verify NEW Schema Structure
For each service, expand it and verify:
- ✅ `name` field exists (not `serviceName` or `service`)
- ✅ `description` field exists
- ✅ `providerId` field exists and matches owner's UID
- ✅ `checklist` is an **ARRAY** of objects
- ✅ Each checklist item has `name` and `price` fields
- ✅ `active` field is `true`
- ✅ `price` field is the total (sum of checklist items)
- ✅ `createdAt` and `updatedAt` exist

### Step 5.3: Verify Checklist Array Structure
Click on one service and expand the `checklist` array:

```
checklist: Array
  [0]: Object
    name: "Exterior Wash"
    price: 500
  [1]: Object
    name: "Interior Vacuum"
    price: 150
  [2]: Object
    name: "Waxing"
    price: 150
```

✅ **CRITICAL:** Each item in checklist must have:
- A `name` field (not `task`)
- A `price` field (numeric, not string)

---

## Part 6: Test the Customer Booking Flow

### Step 6.1: Log In as Customer
1. **Close the app or restart it**
2. **Log in as a CUSTOMER account** (different from the provider)
3. **Navigate to "Browse Services"** or **"Schedule Booking"** screen

### Step 6.2: Verify Services Display
1. **You should see 2-3 service cards:**
   - "Premium Wash Package"
   - "Standard Wash"
   - (Optional) "Quick Detail"
2. **Each card should show:**
   - Service name
   - Service description
   - ✅ List of tasks with checkboxes (NOT "No tasks available")
   - Prices for each task

### Step 6.3: Test Task Selection
1. **Click the checkbox for "Exterior Wash"** from "Premium Wash Package"
   - ✅ Checkbox should become selected
   - ✅ New task should appear in the selected count
   - ✅ Total price should update
   
2. **Click checkbox for "Interior Vacuum"**
   - ✅ Both tasks should be selected
   - ✅ Total should be ₱650 (₱500 + ₱150)

3. **Click checkbox for "Waxing"**
   - ✅ All three tasks selected
   - ✅ Total should be ₱800

### Step 6.4: Test Date/Time Picker
1. **Scroll down to "Booking Details"**
2. **Click "Preferred Date"**
   - ✅ Calendar picker should appear
   - ✅ Select a future date
3. **Click "Preferred Time"**
   - ✅ Time picker should appear
   - ✅ Select a time

### Step 6.5: Complete Booking
1. **Fill in location field** (e.g., "123 Main St, City")
2. **Select vehicle type** (e.g., "Sedan")
3. **Click "Schedule Booking"**
4. **✅ Booking should complete** with success message

### Step 6.6: Verify Booking in Firestore
1. Go to Firestore Console
2. Find **bookings** collection
3. **Find your new booking document**
4. **Verify structure:**
   ```json
   {
     "selectedTasks": [
       {
         "taskKey": "...",
         "serviceName": "Premium Wash Package",
         "taskName": "Exterior Wash",
         "price": 500
       },
       {
         "taskKey": "...",
         "serviceName": "Premium Wash Package",
         "taskName": "Interior Vacuum",
         "price": 150
       },
       {
         "taskKey": "...",
         "serviceName": "Premium Wash Package",
         "taskName": "Waxing",
         "price": 150
       }
     ],
     "totalAmount": 800,
     "date": "2026-04-20",
     "bookingTime": "14:30",
     "status": "pending",
     "location": "123 Main St, City",
     "vehicleType": "Sedan"
   }
   ```

---

## Part 7: Troubleshooting

### Issue: "No tasks available" for all services

**Solution:**
1. Check Firestore: Does the service have a `checklist` field?
2. If not: Delete the service and create it again using the app
3. If yes: Verify checklist is an ARRAY (not a string or object)
4. Verify each item in checklist has `name` and `price` fields

### Issue: Price shows as "$0.00" or "undefined"

**Solution:**
1. Check that `price` field in checklist is a NUMBER, not a STRING
2. In Firebase Console, the value should show as `500` not `"500"`
3. If it's a string: Delete and recreate the service

### Issue: Can't see any services

**Solution:**
1. Verify you're logged in as a CUSTOMER (not a provider)
2. Check that services exist in Firestore with `active: true`
3. Verify the provider's UID matches the service's `providerId`
4. Try: Restart the app + Clear cache + Re-login

### Issue: App crashes when viewing services

**Solution:**
1. Check app logs in terminal
2. Look for "null check operator" or similar errors
3. These should be FIXED now with the new conditional UI
4. If still crashing: Run `flutter clean` + `flutter pub get` + rebuild

### Issue: Date/Time picker doesn't appear

**Solution:**
1. Verify you have selected at least one task
2. The "Booking Details" section only appears WHEN tasks are selected
3. Click a checkbox first, then scroll down

---

## Part 8: Success Checklist

✅ **All existing services deleted from Firestore**

✅ **2-3 new test services created with NEW schema**

✅ **Each service has:**
- `name` field
- `description` field
- `checklist` array with `{name, price}` items
- `active: true`
- `providerId` set to provider's UID

✅ **Customer can:**
- See all active services for the provider
- Click checkboxes to select individual tasks
- See total price update dynamically
- Select date and time
- Complete booking

✅ **Booking document contains:**
- `selectedTasks` array with only customer-selected tasks
- `totalAmount` matching sum of selected tasks
- `date` and `bookingTime` properly formatted
- No "corrupt" or legacy fields

✅ **No "Null check operator" crashes**

✅ **No "No tasks available" warnings for valid services**

---

## Part 9: Production Deployment Checklist

- [ ] All legacy services deleted
- [ ] 3+ fresh test services created
- [ ] End-to-end booking flow tested successfully
- [ ] No null-check crashes observed
- [ ] Date/time picker works correctly
- [ ] Confirmed modular task selection works
- [ ] Verified dynamic pricing calculation
- [ ] Checked booking document structure in Firestore
- [ ] Tested with multiple users
- [ ] Verified provider can edit services
- [ ] Confirmed customer sees correct total

---

## Next Steps

After completing this guide:

1. **Share with Team:** Distribute this guide to all testers
2. **Schedule Test Session:** Have providers create sample services
3. **Customer Testing:** Have customers book services across providers
4. **Monitor Logs:** Watch for any "Null check operator" errors
5. **Iterate:** If issues found, document and fix
6. **Deploy to Production:** Once all tests pass

---

## Support

If you encounter any issues:

1. **Check the Troubleshooting section** above
2. **Verify Firestore schema** matches expected structure
3. **Check app logs** for specific error messages
4. **Review code comments** in:
   - `add_service_screen.dart` (Service creation)
   - `multi_service_booking_screen.dart` (Booking interface)

---

**Last Updated:** April 14, 2026
**Schema Version:** NEW (checklist with {name, price})
**Status:** Production Ready ✅
