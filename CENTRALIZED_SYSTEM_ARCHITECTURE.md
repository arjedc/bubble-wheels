# CarWash App - Centralized System Architecture
**Last Updated:** Phase 5 - Complete System Rebuild with State Locking

## 🎯 Overview

This document outlines the complete, centralized, non-nullable architecture for the CarWash App, focusing on:
- **Owner Services Management**: Clean inventory with sub-tasks and pricing
- **Customer Service Browsing**: Global service discovery with modular booking
- **Job Management**: Owner state-locking mechanism preventing multi-job chaos
- **Mandatory Date/Time Selection**: Complete booking workflow

---

## Architecture Diagram

```
FIRESTORE COLLECTIONS
├── services
│   ├── serviceName: String
│   ├── serviceDescription: String  
│   ├── providerId: String (owner)
│   ├── serviceTypes: [{task: String, price: double}, ...]
│   ├── totalPrice: double (sum of all tasks)
│   ├── active: boolean
│   └── createdAt: Timestamp
│
└── bookings
    ├── bookingId: String
    ├── userId: String (customer)
    ├── providerId: String (owner)
    ├── selectedTasks: [{taskIndex: int, task: String, price: double}, ...]
    ├── totalAmount: double
    ├── status: "pending", "assigned", "in_progress", "completed", "cancelled"
    ├── date: String (YYYY-MM-DD)
    ├── bookingTime: String (HH:MM)
    ├── location: String
    ├── customerName/Email/Phone: String
    └── createdAt/updatedAt: Timestamp

UI NAVIGATION FLOW
├── OWNER DASHBOARD (owner_dashboard.dart)
│   ├── Tab 1: Dashboard
│   ├── Tab 2: Management ← NEW HUB
│   │   ├── Button: My Services → owner_services_list_screen.dart
│   │   ├── Button: Job Management → owner_job_management_screen.dart
│   │   └── Quick Stats (Pending/In Progress/Completed)
│   └── Tab 3: Profile
│
├── OWNER SERVICES LIST (owner_services_list_screen.dart) [NEW]
│   ├── StreamBuilder: All owner's services
│   ├── Each service card shows:
│   │   ├── Service name + description
│   │   ├── Sub-tasks breakdown with individual prices
│   │   ├── Total price (calculated sum)
│   │   ├── Edit button → add_service_screen.dart
│   │   └── Delete button
│   └── FAB: Add Service → add_service_screen.dart
│
├── ADD SERVICE SCREEN (add_service_screen.dart) [REWRITTEN]
│   ├── Service name + description input
│   ├── Dynamic task list with:
│   │   ├── "Add Task" button → _ServiceTypeDialog
│   │   ├── Task name + price entry
│   │   └── Pre-defined task templates
│   └── Saves with NEW SCHEMA: serviceTypes array
│
├── OWNER JOB MANAGEMENT (owner_job_management_screen.dart) [NEW]
│   ├── Tab 1: Pending Bookings
│   │   ├── List of "pending" status bookings
│   │   └── "Accept Job" button → triggers STATE LOCKING
│   └── Tab 2: In Progress Jobs
│       ├── List of "assigned" and "in_progress" bookings
│       ├── "Mark Complete" button → resets owner to AVAILABLE
│       └── "Cancel Job" button → reverts status
│
├── CUSTOMER HOME (customer_home.dart) [UPDATED NAV]
│   ├── Browse tab: View all available services
│   ├── "View All" button → AllServicesScreen
│   └── Service card: Click → service_detail_booking_page.dart
│
└── SERVICE DETAIL & BOOKING (service_detail_booking_page.dart) [COMPLETE]
    ├── Service name + description + price
    ├── Multi-select CHECKBOXES for individual tasks
    ├── MANDATORY date picker (future dates, 30-day range)
    ├── MANDATORY time picker (24-hour format)
    ├── Live total price calculation
    ├── Submit button DISABLED until date + time selected
    └── Creates booking with selectedTasks array (only chosen tasks)
```

---

## Key Data Schemas

### Service Document (NEW SCHEMA)
```dart
{
  'serviceName': 'Premium Car Wash',
  'serviceDescription': 'Complete 2-hour wash with wax',
  'providerId': 'owner-uid-xyz',
  'serviceTypes': [
    {'task': 'Exterior Wash', 'price': 500.0},
    {'task': 'Interior Vacuum', 'price': 150.0},
    {'task': 'Wax & Polish', 'price': 350.0},
  ],
  'totalPrice': 1000.0,  // SUM of all prices
  'active': true,
  'createdAt': Timestamp.now(),
  'updatedAt': Timestamp.now(),
}
```

### Booking Document (NEW SCHEMA)
```dart
{
  'bookingId': 'booking-uuid-abc',
  'userId': 'customer-uid-123',
  'providerId': 'owner-uid-xyz',
  'customerName': 'John Doe',
  'customerEmail': 'john@example.com',
  'customerPhone': '09123456789',
  'serviceName': 'Premium Car Wash',
  'serviceId': 'service-doc-id',
  'selectedTasks': [
    {'taskIndex': 0, 'task': 'Exterior Wash', 'price': 500.0},
    {'taskIndex': 2, 'task': 'Wax & Polish', 'price': 350.0},
  ],
  'totalAmount': 850.0,  // Sum of selected tasks
  'vehicleType': 'Sedan',
  'location': '123 Main St, City',
  'date': '2026-04-20',
  'bookingTime': '14:30',
  'status': 'pending',  // Can be: pending, assigned, in_progress, completed, cancelled
  'createdAt': Timestamp.now(),
  'updatedAt': Timestamp.now(),
}
```

---

## Null-Safety Implementation

### Safe Field Extraction Pattern
```dart
// ✅ CORRECT: Use null-coalescing with type casting
final String serviceName = (data['serviceName'] as String?) ?? 'Unnamed Service';
final double price = _safeDoubleValue(data['price']); // 0.0 if null/invalid
final List<dynamic> tasks = (data['serviceTypes'] as List?) ?? [];

// ✅ SAFE: Type filtering
final List<Map<String, dynamic>> serviceTypes = 
    tasks.whereType<Map<String, dynamic>>().toList();

// ❌ WRONG: Force unwrap (will crash)
final String name = data['serviceName'] as String; // NO!
```

### Safe Double Extraction Helper
```dart
double _safeDoubleValue(dynamic value) {
  if (value == null) return 0.0;
  if (value is double) return value;
  if (value is int) return value.toDouble();
  if (value is String) {
    try {
      return double.parse(value);
    } catch (e) {
      return 0.0;
    }
  }
  return 0.0;
}
```

### Fallback UI (NOT Red Screens)
```dart
// ✅ CORRECT: Empty state handling
if (docs.isEmpty) {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.inbox, size: 60, color: Colors.grey[300]),
        const SizedBox(height: 16),
        const Text('No services created', style: TextStyle(fontSize: 16)),
      ],
    ),
  );
}

// ✅ CORRECT: Safe StreamBuilder
StreamBuilder<QuerySnapshot>(
  stream: firestore.collection('services').snapshots(),
  builder: (context, snapshot) {
    // Safe extraction: docs will never be null
    final docs = snapshot.data?.docs ?? [];
    
    if (docs.isEmpty) return _emptyStateUI();
    
    return ListView.builder(
      itemCount: docs.length,
      itemBuilder: (context, index) {
        final data = docs[index].data() as Map<String, dynamic>?;
        if (data == null) return const SizedBox(); // Skip null docs
        return _buildCard(context, data);
      },
    );
  },
);
```

---

## Owner State Locking Mechanism

### Problem
If owner accepts Job A while already tracking Job B, they could miss updates or the system gets confused about which job is active.

### Solution: STATE LOCKING

**Flow:**
```
1. Owner sees PENDING bookings
2. Owner clicks "Accept Job"
   ↓
3. Check: Does owner have active job (status='assigned' OR 'in_progress')?
   - YES → Show error: "Complete current job first"
   - NO → Proceed to step 4
   ↓
4. Update booking.status: "pending" → "assigned"
5. Set booking.assignedTo: "owner-uid"
6. Owner now LOCKED into this job
   ↓
7. Show: IN PROGRESS tab with only THIS job
8. Disable other "Accept" buttons (they don't exist - only ONE active)
   ↓
9. Owner clicks "Mark Complete"
10. Update booking.status: "assigned" → "completed"
11. Owner state RESETS to AVAILABLE
12. Can now accept new jobs
```

### Code Example (owner_job_management_screen.dart)
```dart
/// Accept job - locks owner into tracking mode
Future<void> _acceptJob(BuildContext context, String bookingId, ...) async {
  final currentUser = FirebaseAuth.instance.currentUser;

  // STATE LOCKING CHECK
  final activeJobs = await FirebaseFirestore.instance
      .collection('bookings')
      .where('providerId', isEqualTo: currentUser.uid)
      .where('status', whereIn: ['assigned', 'in_progress'])
      .get();

  // If owner already has active job, REJECT new acceptance
  if (activeJobs.docs.isNotEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('You have an active job. Complete it first.'),
        backgroundColor: Colors.red,
      ),
    );
    return; // ← LOCKED OUT
  }

  // Only if no active jobs, allow acceptance
  await FirebaseFirestore.instance
      .collection('bookings')
      .doc(bookingId)
      .update({
        'status': 'assigned',
        'assignedTo': currentUser.uid,
        'acceptedAt': DateTime.now(),
      });

  // Now owner is LOCKED into this specific job
}

/// Complete job - resets owner to available
Future<void> _completeJob(BuildContext context, String bookingId, ...) async {
  await FirebaseFirestore.instance
      .collection('bookings')
      .doc(bookingId)
      .update({
        'status': 'completed',
        'completedAt': DateTime.now(),
      });

  // Owner state is now RESET to AVAILABLE
  // They can accept new jobs again
}
```

---

## File Structure & Responsibilities

| File | Purpose | Key Features |
|------|---------|--------------|
| `owner_services_list_screen.dart` | Display owner's service inventory | Clean list, edit/delete buttons, StreamBuilder |
| `owner_job_management_screen.dart` | Accept and track jobs with state locking | Pending tab, In Progress tab, accept/complete/cancel |
| `add_service_screen.dart` | Create/edit services with dynamic tasks | NEW SCHEMA (serviceTypes array), task templates |
| `service_detail_booking_page.dart` | Customer books tasks with mandatory date/time | Multi-select checkboxes, date picker, time picker |
| `owner_dashboard.dart` | Owner main hub | Tab navigation to Services/Jobs/Profile |
| `customer_home.dart` | Customer browse and book services | Browse services, navigate to booking page |

---

## Testing Workflows

### Test 1: Owner Creates Service
1. Login as owner
2. Dashboard → Management tab
3. Click "My Services"
4. Click FAB "Add Service"
5. Enter: Name, Description, Add 3 tasks with prices
6. Click Save
7. ✅ Should appear in services list
8. Verify Firestore: `services` collection has document with `serviceTypes` array

### Test 2: Customer Discovers & Books
1. Login as customer
2. Home tab → "Browse"
3. Click "View All"
4. Click service created in Test 1
5. Select 2 tasks via checkboxes
6. Pick date (tomorrow)
7. Pick time (14:30)
8. Click Confirm Booking
9. ✅ Booking appears in Firestore with `selectedTasks` array (only 2, not all 3)

### Test 3: Owner Accepts Job (Single Active Job)
1. Login as owner
2. Dashboard → Management tab
3. Click "Job Management"
4. Pending tab → See booking from Test 2
5. Click "Accept Job"
6. ✅ Booking → "assigned" status
7. Tab switches to "In Progress"
8. ✅ Job visible in "In Progress"

### Test 4: State Locking (Multi-Job Prevention)
1. Create 2nd booking while job from Test 3 is active
2. Owner tries to "Accept" 2nd job
3. ✅ Shows error: "Complete current job first"
4. Confirm only 1 job in "In Progress" tab

### Test 5: Owner Completes Job
1. In "In Progress" tab (from Test 4)
2. Click "Mark Complete" on active job
3. ✅ Status → "completed"
4. ✅ Pending tab now empty or shows new jobs
5. ✅ Owner can now accept TEST_JOB_2

### Test 6: Edit Service
1. Dashboard → Management → "My Services"
2. Click "Edit" on created service
3. Change task name or price
4. Save
5. ✅ Updated in Firestore
6. ✅ Changes visible in services list

### Test 7: Delete Service  
1. Dashboard → Management → "My Services"
2. Click "Delete" on service
3. Confirm
4. ✅ Removed from list
5. ✅ Firestore document deleted

---

## Firestore Queries Used

### Owner's Services
```dart
FirebaseFirestore.instance
    .collection('services')
    .where('providerId', isEqualTo: ownerId)
    .orderBy('createdAt', descending: true)
    .snapshots()
```

### Pending Bookings for Owner
```dart
FirebaseFirestore.instance
    .collection('bookings')
    .where('providerId', isEqualTo: ownerId)
    .where('status', isEqualTo: 'pending')
    .snapshots()
```

### Active Jobs (State Locking Check)
```dart
FirebaseFirestore.instance
    .collection('bookings')
    .where('providerId', isEqualTo: ownerId)
    .where('status', whereIn: ['assigned', 'in_progress'])
    .get()
```

### All Active Services (Customer Browse)
```dart
FirebaseFirestore.instance
    .collection('services')
    .where('active', isEqualTo: true)
    .snapshots()
```

---

## Debugging Checklist

- [ ] Verify Firestore collections exist: `services`, `bookings`, `users`
- [ ] Check service document has `serviceTypes` array (not just `checklist`)
- [ ] Ensure all timestamps use `Timestamp.now()` not `DateTime.now()`
- [ ] Verify null-safety: All field access uses `as Type? ?? default`
- [ ] Check empty states: No red screen crashes, show fallback UI
- [ ] Verify state locking: Accept 2nd job shows error when 1st active
- [ ] Test mobile layout: Cards not overflowing, buttons accessible
- [ ] Check date picker: Allows future dates only, 30-day range
- [ ] Check time picker: Allows any time of day

---

## Common Issues & Fixes

### Issue: "Null check operator used on null value"
**Cause:** Force unwrap with `!` or direct access without type casting
**Fix:** Use `as Type? ?? default` pattern

### Issue: Red screen when no services exist
**Cause:** Missing null check in list builders
**Fix:** Add `if (docs.isEmpty) return emptyStateUI()`

### Issue: Multiple jobs accepted simultaneously
**Cause:** No state locking check before accept
**Fix:** Query active jobs, check count > 0, reject if true

### Issue: Date picker allows past dates
**Cause:** `firstDate` set to `DateTime.now()` without validation
**Fix:** Already correct in service_detail_booking_page.dart

### Issue: Total price wrong
**Cause:** Summing from incorrect field or null values
**Fix:** Use `_safeDoubleValue()` helper, sum selected tasks not all tasks

---

## Next Steps (Future Phases)

1. **Payment Integration**: Stripe/GCash integration for actual payments
2. **Customer Live Tracking**: Map-based tracking of owner's location
3. **Notifications**: Push notifications for booking updates
4. **Reviews & Ratings**: Customer can rate service after completion
5. **Analytics**: Owner dashboard showing revenue, job completion rate
6. **Availability Calendar**: Owner can set available time slots

---

## Files Modified in Phase 5

✅ Created: `owner_services_list_screen.dart` (NEW - 350+ lines)
✅ Created: `owner_job_management_screen.dart` (NEW - 600+ lines)  
✅ Updated: `owner_dashboard.dart` (Removed job cards, added navigation hub)
✅ Updated: `add_service_screen.dart` (Already has NEW schema from Phase 3)
✅ Verified: `service_detail_booking_page.dart` (Already complete from Phase 3)
✅ Verified: `customer_home.dart` (Navigation already updated)

**Compilation Status:** ✅ ZERO ERRORS

---

## Glossary

| Term | Meaning |
|------|---------|
| **Service** | Package offered by owner (e.g., "Premium Wash") |
| **Service Type** | Individual task within service (e.g., "Exterior Wash") |
| **Booking** | Customer's order for selected tasks on specific date/time |
| **State Locking** | Preventing owner from accepting multiple simultaneous jobs |
| **Selected Tasks** | Array of only tasks customer chose (not entire service) |
| **Total Price** | Sum of all selected task prices |
| **null-safe** | Using `as Type? ?? default` to never crash on null |
| **Fallback UI** | Message displayed instead of null/loading error |
| **StreamBuilder** | Widget that rebuilds on Firestore changes in real-time |

---

**Architecture Version:** 5.0
**Schema Version:** 2.0 (NEW - serviceTypes array)
**Status:** Ready for Integration Testing
