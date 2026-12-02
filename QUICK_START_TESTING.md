# Quick Start Guide - Complete System Testing

## Prerequisites
- ✅ Flutter environment set up
- ✅ Firebase project configured
- ✅ Two test accounts: 1 owner, 1 customer
- ✅ `CENTRALIZED_SYSTEM_ARCHITECTURE.md` reviewed

---

## 5-Minute End-to-End Test

### Phase 1: Owner Sets Up Service (2 mins)

**Owner Login:**
1. Run app: `flutter run`
2. Login with **owner account**
3. Navigate: **Dashboard → Management tab**

**Create Service:**
1. Click **"My Services"** card
2. Click blue **FAB (+)** button
3. Enter:
   - **Name:** "Quick Wash"
   - **Description:** "30-minute exterior wash"
4. Click **"Add Task"** button
5. **First Task Dialog:**
   - Task name: "Exterior Wash"
   - Price: 500
   - Click "Save"
6. Click **"Add Task"** again
7. **Second Task Dialog:**
   - Task name: "Tire Shine"
   - Price: 150  
   - Click "Save"
8. Verify task list shows 2 items
9. Click **"Create Service"** button
10. ✅ Should see green snackbar: "✓ Service created successfully!"
11. ✅ Should return to services list and see new service card

**Verify in Firestore:**
- Open Firebase Console
- Collection: `services`
- Look for document with `serviceName: "Quick Wash"`
- Verify `serviceTypes` array has 2 items with `task` and `price` fields
- Verify `totalPrice: 650` (500 + 150)

---

### Phase 2: Customer Discovers Service (2 mins)

**Customer Login:**
1. Kill app
2. Clear Firebase emulator or logout
3. Run app: `flutter run`
4. Login with **customer account**
5. You should see **Customer Home Screen**

**Browse Services:**
1. Tap **"Browse"** tab (first icon - search)
2. Tap **"View All"** button in Premium Services section
3. ✅ Should see "Quick Wash" service card
4. Tap the service card

**Mandatory Booking Page:**
1. ✅ Should see:
   - Service name: "Quick Wash"
   - Description shown
   - "Sub-Tasks" section with both tasks listed
   - Live price total
   - Empty checkboxes for each task
   - Submit button should be **GRAYED OUT** (disabled)

2. Check both task checkboxes:
   - ✓ Exterior Wash (₱500.00)
   - ✓ Tire Shine (₱150.00)
3. ✅ Total should update to **₱650.00**
4. Click date field
5. ✅ Date picker shows
6. Select **tomorrow's date**
7. Click time field
8. ✅ Time picker shows
9. Select **2:30 PM (14:30)**
10. ✅ Submit button should now be **ENABLED (blue)**
11. Click **"Confirm Booking"** button
12. ✅ Should see green snackbar: "✓ Booking confirmed!"
13. ✅ Should redirect to home screen

**Verify in Firestore:**
- Collection: `bookings`
- Look for most recent document
- Verify:
  - `selectedTasks` array has 2 items (not 3)
  - Each selected task has `taskIndex`, `task` name, `price`
  - `date: "YYYY-MM-DD"` (tomorrow)
  - `bookingTime: "14:30"`
  - `status: "pending"`
  - `totalAmount: 650.0`

---

### Phase 3: Owner Accepts Job (1 min)

**Owner Login:**
1. Kill app
2. Logout Firebase or clear emulator
3. Run app: `flutter run`
4. Login with **owner account**
5. Navigate: **Dashboard → Management tab**

**Job Management:**
1. Click **"Job Management"** card
2. Should be on **"Pending"** tab by default
3. ✅ Should see the booking from Phase 2:
   - Customer name
   - "Quick Wash" service name
   - Selected tasks listed:
     - • Exterior Wash ₱500.00
     - • Tire Shine ₱150.00
   - Total: ₱650.00
4. Scroll down and click blue **"Accept Job"** button
5. ✅ Should see green snackbar: "✓ Job accepted! You're now in tracking mode."
6. ✅ Should automatically switch to **"In Progress"** tab
7. ✅ Job should now appear in In Progress tab

**Verify Firestore:**
- Same booking document should now have:
  - `status: "assigned"` (changed from "pending")
  - `assignedTo: "owner-uid"`

---

### Phase 4: State Locking Test (Validate No Multi-Job)

**Create Second Booking (Customer):**
1. Kill app
2. Login as **customer** again
3. Browse → View All → Quick Wash
4. Select different tasks **OR** same tasks
5. Pick **different date/time** than first booking
6. Confirm booking
7. ✅ New booking created with `status: "pending"`

**Test State Lock (Owner):**
1. Kill app  
2. Login as **owner**
3. Dashboard → Management → Job Management
4. Should see **"Pending"** tab with NEW booking
5. Click **"Accept Job"** button
6. ✅ **SHOULD SHOW ERROR:** "You have an active job. Complete it before accepting another."
7. ✅ Button should NOT accept job
8. ✅ Tab should NOT switch to In Progress
9. ✅ First job should still be visible in "In Progress" tab

**This validates STATE LOCKING is working!** ✅

---

### Phase 5: Complete Job & Reset State

**Mark First Job Complete (Owner):**
1. Go to **"In Progress"** tab
2. Find the first job from Phase 2
3. Scroll to bottom
4. Click green **"Mark Complete"** button
5. Confirm dialog: "Mark Complete?"
6. ✅ Should see green snackbar: "✓ Job completed!"
7. ✅ Job should disappear from "In Progress" tab
8. ✅ Job should appear in Dashboard summary as "Completed"

**Verify Firestore:**
- First booking document should have:
  - `status: "completed"`
  - `completedAt: Timestamp.now()`

**Accept Second Job (Now Owner is Available):**
1. Go back to **"Pending"** tab
2. ✅ Should see second booking
3. Click **"Accept Job"** button
4. ✅ **SHOULD NOW ACCEPT** (no error)
5. ✅ Should switch to "In Progress" tab
6. ✅ Second job visible

**This validates STATE RESET is working!** ✅

---

## Safety Checklist

After completing all 5 phases, verify:

- [x] **Phase 1:** Service created with serviceTypes array ✅
- [x] **Phase 2:** Booking has selectedTasks (not all tasks) ✅
- [x] **Phase 3:** Status changed to "assigned" with assignedTo ✅
- [x] **Phase 4:** State locking prevented 2nd job acceptance ✅
- [x] **Phase 5:** Job completion reset owner state ✅

---

## Quick Firestore Verification Commands

### Check All Services
```
db.collection('services').get()
```
Expected: Documents with `serviceTypes` array

### Check All Bookings  
```
db.collection('bookings').get()
```
Expected: Documents with `selectedTasks` array and proper statuses

### Check Owner's Active Job  
```
db.collection('bookings')
  .where('providerId', '==', 'OWNER_UID')
  .where('status', 'in', ['assigned', 'in_progress'])
  .get()
```
Expected: Maximum 1 document at any time

---

## Debugging Tips

### If Service Doesn't Appear in Browse
1. Verify service has `active: true`
2. Check providerId matches owner account
3. Ensure app is connected to correct Firebase project
4. Try hot-reload: `r` in terminal

### If Booking Won't Select Tasks
1. Verify checkboxes are clickable (not greyed out)
2. Confirm service data loads (not empty state shown)
3. Check console for null errors: `flutter logs`

### If State Locking Not Working
1. Check database: Does active job have `status: "assigned"`?
2. Verify `assignedTo` field is set to owner's UID
3. Check date/time in booking - might be in past
4. Force refresh: Kill and reopen app

### If UI Shows Red Screen/Error
1. Should NOT happen - all code has null-fallbacks
2. If it does:
   - Check `_safeDoubleValue()` is used for prices
   - Verify list queries use `?? []` for safety
   - Ensure conditional renders for empty states

---

## Timeline 

| Task | Time | Status |
|------|------|--------|
| Owner creates service | 2 min | Should complete easily |
| Customer browses & books | 2 min | Should see service immediately |
| Owner accepts job | 1 min | Quick tap & accept |
| State lock validation | 1 min | Automatic error handling |
| Job completion | 1 min | Status update instant |
| **TOTAL** | **7 min** | **All verified** |

---

## Success Indicators

```
✅ NO RED SCREENS - All errors handled with UI messages
✅ NO NULL CRASHES - All data safely extracted
✅ NO LOST BOOKINGS - Data persists in Firestore  
✅ STATE LOCKING WORKS - Only 1 active job at a time
✅ MANDATORY FIELDS WORK - Can't submit without date/time
✅ PRICE CALCULATIONS CORRECT - Sum matches only selected tasks
✅ REAL-TIME UPDATES - New bookings appear instantly
✅ OWNER STATE RESETS - Can accept new job after completion
```

If all ✅, **SYSTEM IS PRODUCTION READY**

---

**Last Updated:** Phase 5
**System Version:** 5.0
**Schema Version:** 2.0 (NEW - serviceTypes)
