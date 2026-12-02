# 🧹 Firestore Data Purge & Fresh Start Guide

## Overview
This guide will help you perform a **complete purge** of legacy service documents and create fresh test data using the **NEW MODULAR CHECKLIST SCHEMA**. This ensures your app works flawlessly with the reinforced null-safety pipeline.

---

## Part 1: Clear Existing Services Collection

### Option A: Use Firebase Console (Recommended for Safety)

1. **Open Firebase Console**
   - Navigate to: [Firebase Console](https://console.firebase.google.com)
   - Select your project: **carwash_app**

2. **Go to Firestore Database**
   ```
   Build → Firestore Database
   ```

3. **Select the `services` Collection**
   - Click on the "services" collection in the left sidebar

4. **Delete All Documents**
   - For each document in the services collection:
     - Click the document ID
     - Click the **trash icon** (🗑️) at the top right
     - Confirm deletion
   
   **Alternative: Batch Delete**
   - Select multiple documents using checkboxes
   - A "Delete" button will appear at the top
   - Click and confirm

5. **Verify Collection is Empty**
   - The services collection should now show "0 documents"

---

## Part 2: Create Fresh Test Services with NEW Schema

### Via Android App (Owner Dashboard)

1. **Log in as Owner**
   - Open the Flutter app
   - Sign in with your owner account

2. **Navigate to Services Tab**
   - Go to Owner Dashboard → Services Management

3. **Add New Service (Premium Package)**
   - Click "Add New Service" button
   - Fill in the following:

   **Service Details:**
   ```
   Service Name: Premium Wash Package
   Description: Complete car wash with detailing
   ```

   **Select Tasks & Set Prices:**
   ```
   ☑ Exterior Wash          → ₱150
   ☑ Interior Vacuum        → ₱100
   ☑ Engine Detailing       → ₱200
   ☑ Waxing                 → ₱300
   ☑ Interior Wipe Down     → ₱50
   ```

   **Summary:**
   - Selected Tasks: 5
   - Total: ₱800

4. **Save Service**
   - Click "Save" button
   - Confirm success message: "✓ Service added successfully!"

---

### Via Android App (Second Test Service)

1. **Add Another Service (Standard Package)**

   **Service Details:**
   ```
   Service Name: Standard Wash
   Description: Quick exterior wash
   ```

   **Select Tasks & Set Prices:**
   ```
   ☑ Exterior Wash          → ₱100
   ☑ Tire Cleaning          → ₱50
   ```

   **Summary:**
   - Selected Tasks: 2
   - Total: ₱150

2. **Save Service**

---

## Part 3: Verify in Firebase Console

### Check NEW Schema Structure

1. **Open Firebase Console** → Firestore Database → Services collection

2. **Click First Service Document** (Premium Wash Package)
   - Expand to see the full structure:

   ```json
   {
     "name": "Premium Wash Package",
     "description": "Complete car wash with detailing",
     "providerId": "owner_uid_123",
     "price": 800.0,
     "checklist": [
       {
         "name": "Exterior Wash",
         "price": 150
       },
       {
         "name": "Interior Vacuum",
         "price": 100
       },
       {
         "name": "Engine Detailing",
         "price": 200
       },
       {
         "name": "Waxing",
         "price": 300
       },
       {
         "name": "Interior Wipe Down",
         "price": 50
       }
     ],
     "rating": 4.5,
     "duration": 30,
     "requiresWater": true,
     "isAvailable": true,
     "active": true,
     "imageType": "sedan",
     "createdAt": "2025-04-14T10:30:00.000Z",
     "updatedAt": "2025-04-14T10:30:00.000Z"
   }
   ```

   **Key Points:**
   - ✅ `checklist` uses `name` (NOT `task`)
   - ✅ All fields are present and initialized
   - ✅ No null values
   - ✅ `providerId` is set to owner's UID

3. **Repeat for Second Service** to confirm

---

## Part 4: Test the Complete Booking Flow

### As Customer

1. **Login as Customer**
   - Log out from owner account
   - Login with customer account

2. **Browse Services**
   - Go to Home → Browse tab
   - You should see the 2 services just created
   - No "Red Screen" crashes!

3. **Start Booking Process**
   - Click on "Premium Wash Package"
   - Navigate to "Select Services"
   - **VERIFY MODULAR CHECKLIST DISPLAYS:**
     - Shows service name: "Premium Wash Package"
     - Shows all 5 tasks:
       - ☐ Exterior Wash - ₱150
       - ☐ Interior Vacuum - ₱100
       - ☐ Engine Detailing - ₱200
       - ☐ Waxing - ₱300
       - ☐ Interior Wipe Down - ₱50

4. **Select Specific Tasks**
   - Check: Exterior Wash (₱150)
   - Check: Interior Vacuum (₱100)
   - Check: Waxing (₱300)
   - **Total Updates: ₱550**

5. **Fill Booking Details**
   - Location: "123 Main St, Downtown"
   - Vehicle: "Sedan"
   - Date: Select any date 7 days from now
   - Time: 10:00 AM

6. **Confirm Booking**
   - Click "Schedule Booking"
   - **Verify Success:**
     - ✓ Green confirmation message
     - ✓ Navigated to Tracking tab
     - ✓ Booking appears with status "PENDING"

7. **View Booking Details**
   - Click on the booking in Tracking
   - **Verify Modular Checklist Display:**
     - Shows 3 selected tasks (not all 5)
     - Correct pricing: ₱150 + ₱100 + ₱300 = ₱550
     - Correct status: PENDING

---

## Part 5: Verify Firestore Booking Document

### Check Booking Schema

1. **Open Firebase Console** → Firestore Database → Bookings collection

2. **Click Latest Booking Document**
   - Verify structure:

   ```json
   {
     "bookingId": "auto_generated_id",
     "userId": "customer_uid_456",
     "providerId": "owner_uid_123",
     "customerName": "Customer Name",
     "customerEmail": "customer@email.com",
     "customerPhone": "+1234567890",
     "selectedTasks": [
       {
         "taskKey": "service_0:0:hash",
         "serviceName": "Premium Wash Package",
         "taskName": "Exterior Wash",
         "price": 150
       },
       {
         "taskKey": "service_0:1:hash",
         "serviceName": "Premium Wash Package",
         "taskName": "Interior Vacuum",
         "price": 100
       },
       {
         "taskKey": "service_0:3:hash",
         "serviceName": "Premium Wash Package",
         "taskName": "Waxing",
         "price": 300
       }
     ],
     "totalAmount": 550,
     "vehicleType": "Sedan",
     "location": "123 Main St, Downtown",
     "date": "2025-04-21",
     "bookingTime": "10:00 AM",
     "status": "pending",
     "time": "2025-04-14T10:30:00.000Z",
     "lastStatusUpdate": "2025-04-14T10:30:00.000Z",
     "createdAt": "2025-04-14T10:30:00.000Z",
     "updatedAt": "2025-04-14T10:30:00.000Z"
   }
   ```

   **Key Points:**
   - ✅ `selectedTasks` only contains 3 items (modular selection)
   - ✅ Each task has `serviceName`, `taskName`, `price`
   - ✅ `totalAmount` is correctly calculated: 550
   - ✅ All timestamps are present
   - ✅ No null values

---

## Part 6: Check Transaction History

### Verify Historical Bookings Display

1. **As Customer**
   - Go to Home → My Bookings or Transaction History
   - Click on a booking to view details

2. **Verify Display Shows NEW Data:**
   - ✅ Task names appear (not services)
   - ✅ Correct total amount
   - ✅ All dates/times display correctly
   - ✅ No crashes or missing fields

---

## Part 7: Full System Testing Checklist

- [ ] Firebase Console shows 0 documents in `services` (before purge confirmation)
- [ ] Fresh services created with NEW schema (`checklist.name` field)
- [ ] Customer can browse services without crashes
- [ ] Modular checklist displays all tasks correctly
- [ ] Task selection updates price dynamically
- [ ] Booking document stores only selected tasks
- [ ] Transaction history displays selected tasks (not full service name)
- [ ] No "Red Screen" null check operator crashes
- [ ] All numeric fields display with correct formatting
- [ ] Date/time fields parse and display correctly

---

## Troubleshooting

### Issue: Services don't appear in customer view

**Solution:**
1. Check `active: true` field in Firestore
2. Verify `providerId` matches the owner's UID
3. Clear app cache: Settings → Apps → Carwash App → Clear Cache
4. Restart app

### Issue: Modular checklist not showing tasks

**Solution:**
1. Verify `checklist` array exists in Firestore
2. Check each item has `name` and `price` fields
3. Run app in debug mode and check console for errors
4. Ensure checklist array is not empty

### Issue: Pricing calculation incorrect

**Solution:**
1. Verify each task `price` is a valid number
2. Check `totalAmount` calculation in booking confirmation
3. Inspect the booking document in Firestore

### Issue: Still seeing old error messages

**Solution:**
1. Hot reload app: R key in terminal
2. Full rebuild: `flutter run --no-build-cache`
3. Clear build folder: `flutter clean`

---

## Success Indicators

✅ **You've succeeded when:**

1. **Zero Null Crashes**: No "Red Screen" error dialogs
2. **Fresh Data**: Only services created during this process appear
3. **Modular Selection**: Customers select individual tasks, not entire services
4. **Dynamic Pricing**: Total updates as tasks are selected/deselected
5. **Clean Bookings**: Booking documents only store selected tasks
6. **Real-Time Sync**: Changes appear instantly across dashboards
7. **Type-Safe Records**: All values are properly typed and initialized

---

## Commands Reference

### Clear App Cache
```bash
flutter clean
flutter pub get
flutter run
```

### Rebuild Completely
```bash
rm -rf build
flutter clean
flutter pub get
flutter run --no-build-cache
```

### Check Errors in Console
```bash
flutter run --verbose
```

---

## Next Steps

After completing this purge:

1. **Monitor for Errors**: Watch console for any null-related warnings
2. **Test Edge Cases**: Try creating bookings with minimum/maximum selections
3. **Load Testing**: Create multiple services and verify performance
4. **UI Validation**: Check all screens render correctly with new data
5. **Battery/Network**: Test on poor network conditions

---

## Additional Notes

- **Backup**: Take screenshots of new services before heavy testing
- **Rollback**: If needed, services can be recreated without modifying code
- **Schema Migration**: OLD format (`task` field) is still supported during edits
- **Real-Time**: All changes sync instantly via Firestore StreamBuilders

---

**🎉 You're now running the carwash app with a robust, null-safe data pipeline!**
