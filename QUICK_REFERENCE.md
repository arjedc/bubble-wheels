# ⚡ Quick Reference: New Booking Flow

## Customer Journey: Modular Checklist Selection

```
┌─────────────────────────────────────────────────────────┐
│ CUSTOMER HOME SCREEN                                    │
│ • Browse (NEW: Modular Services)                        │
│ • Tracking (Real-time status)                           │
│ • My Bookings (Transaction history)                     │
│ • Profile                                               │
└─────────────────────────────────────────────────────────┘
                         ↓
                    Browse Tab
                    (Service List)
                         ↓
┌─────────────────────────────────────────────────────────┐
│ SERVICES AVAILABLE                                      │
│ • Premium Wash Package (₱800)                           │
│   → 5 individual tasks to choose from                   │
│ • Standard Wash (₱150)                                  │
│   → 2 individual tasks to choose from                   │
└─────────────────────────────────────────────────────────┘
                         ↓
              Click "Premium Wash Package"
                         ↓
┌─────────────────────────────────────────────────────────┐
│ MODULAR CHECKLIST BOOKING SCREEN (NEW!)                │
│                                                         │
│ Available Services & Tasks                              │
│                                                         │
│ Premium Wash Package                                    │
│ Complete car wash with detailing                        │
│                                                         │
│ ☐ Exterior Wash              ₱150                       │
│ ☑ Interior Vacuum            ₱100  (SELECTED)           │
│ ☐ Engine Detailing           ₱200                       │
│ ☑ Waxing                     ₱300  (SELECTED)           │
│ ☑ Interior Wipe Down         ₱50   (SELECTED)           │
│                                                         │
│ ─────────────────────────────────────────────           │
│ Selected Tasks: 3                                       │
│ Total Amount: ₱450                                      │
│ ─────────────────────────────────────────────           │
│                                                         │
│ Booking Details:                                        │
│ Location:      [123 Main St, Downtown]                 │
│ Vehicle:       [Sedan ▼]                               │
│ Date:          [2025-04-21]                            │
│ Time:          [10:00 AM]                              │
│                                                         │
│ [Schedule Booking]                                      │
│                                                         │
└─────────────────────────────────────────────────────────┘
                         ↓
              Customer clicks 3 tasks
              (Interior Vacuum, Waxing,
               Interior Wipe Down)
                         ↓
                  Fill in details
                         ↓
                 Click "Schedule"
                         ↓
┌─────────────────────────────────────────────────────────┐
│ CONFIRMATION SCREEN                                     │
│                                                         │
│ ✓ Booking Confirmed!                                    │
│ Your car will be shiny soon!                            │
│                                                         │
│ [Go Home]                                               │
│                                                         │
└─────────────────────────────────────────────────────────┘
                         ↓
           Redirects to Tracking Tab
                         ↓
┌─────────────────────────────────────────────────────────┐
│ TRACKING TAB (LIVE)                                     │
│                                                         │
│ Premium Wash Package (3 tasks selected)                 │
│ Interior Vacuum, Waxing, Interior Wipe Down             │
│ ₱450 • PENDING                                          │
│                                                         │
│ Status: 🟡 PENDING                                      │
│ [View Details]                                          │
│                                                         │
└─────────────────────────────────────────────────────────┘
                         ↓
           Customer clicks "View Details"
                         ↓
┌─────────────────────────────────────────────────────────┐
│ BOOKING DETAILS SCREEN                                  │
│                                                         │
│ ✓ Booking PENDING                                       │
│                                                         │
│ Customer:    John Doe                                   │
│ Status:      PENDING                                    │
│ Vehicle:     Sedan                                      │
│ Location:    123 Main St, Downtown                      │
│ Scheduled:   Apr 21, 2025                               │
│ Time:        10:00 AM                                   │
│                                                         │
│ ─────────────────────────────────────────────           │
│ Selected Tasks:          3 items                        │
│                                                         │
│ Premium Wash Package                                    │
│ • Interior Vacuum                  ₱100                 │
│ • Waxing                           ₱300                 │
│ • Interior Wipe Down               ₱50                  │
│                                                         │
│ ─────────────────────────────────────────────           │
│ Total Amount: ₱450                                      │
│ ═════════════════════════════════════════════           │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

---

## Firestore Data Structure

### Services Collection Document
```
Service ID: abc123xyz
├─ name: "Premium Wash Package"
├─ description: "Complete car wash with detailing"
├─ providerId: "owner_uid"
├─ price: 800.0
├─ checklist: [
│   ├─ {name: "Exterior Wash", price: 150}
│   ├─ {name: "Interior Vacuum", price: 100}
│   ├─ {name: "Engine Detailing", price: 200}
│   ├─ {name: "Waxing", price: 300}
│   └─ {name: "Interior Wipe Down", price: 50}
│ ]
├─ rating: 4.5
├─ duration: 30
├─ active: true
├─ createdAt: Timestamp
└─ updatedAt: Timestamp
```

### Bookings Collection Document
```
Booking ID: def456uvw
├─ bookingId: "def456uvw"
├─ userId: "customer_uid"
├─ providerId: "owner_uid"
├─ selectedTasks: [
│   ├─ {
│   │   taskKey: "abc123xyz:1:hash",
│   │   serviceName: "Premium Wash Package",
│   │   taskName: "Interior Vacuum",
│   │   price: 100
│   │ }
│   ├─ {
│   │   taskKey: "abc123xyz:3:hash",
│   │   serviceName: "Premium Wash Package",
│   │   taskName: "Waxing",
│   │   price: 300
│   │ }
│   └─ {
│   │   taskKey: "abc123xyz:4:hash",
│   │   serviceName: "Premium Wash Package",
│   │   taskName: "Interior Wipe Down",
│   │   price: 50
│   │ }
│ ]
├─ totalAmount: 450
├─ status: "pending"
├─ location: "123 Main St, Downtown"
├─ vehicleType: "Sedan"
├─ date: "2025-04-21"
├─ bookingTime: "10:00 AM"
├─ createdAt: Timestamp
├─ updatedAt: Timestamp
└─ time: Timestamp
```

---

## Key Code Snippets

### Safe Service Fetch
```dart
final docs = snapshot.data?.docs ?? [];
if (docs.isEmpty) return emptyState;
for (var serviceDoc in docs) {
  final serviceData = serviceDoc.data() as Map<String, dynamic>?;
  if (serviceData == null) continue;  // Skip corrupt docs
  
  final String name = (serviceData['name'] as String?) ?? 'Service';
  final List checklist = (serviceData['checklist'] as List?) ?? [];
}
```

### Modular Task Selection
```dart
// User selects specific tasks
void _toggleTask(String taskKey, String serviceName, 
                 String taskName, double price) {
  setState(() {
    if (_selectedTasks.containsKey(taskKey)) {
      _selectedTasks.remove(taskKey);  // Deselect
    } else {
      _selectedTasks[taskKey] = {
        'serviceName': serviceName,
        'taskName': taskName,
        'price': price,
      };
    }
    _updateTotal();
  });
}

// Calculate total from selected tasks
void _updateTotal() {
  double total = 0.0;
  _selectedTasks.forEach((_, taskData) {
    final price = taskData['price'];
    if (price is num) total += price.toDouble();
  });
  setState(() => _totalPrice = total);
}
```

### Create Booking with Selected Tasks
```dart
final List<Map<String, dynamic>> tasksList = 
    _selectedTasks.entries.map((e) {
  return {
    'taskKey': e.key,
    'serviceName': (e.value['serviceName'] as String?) ?? 'Service',
    'taskName': (e.value['taskName'] as String?) ?? 'Task',
    'price': _safeDoubleValue(e.value['price']),
  };
}).toList();

await FirebaseFirestore.instance
    .collection('bookings')
    .add({
  'userId': user.uid,
  'selectedTasks': tasksList,      // ✅ Only selected
  'totalAmount': _totalPrice,      // ✅ From selection
  'status': 'pending',
  // ... other fields
});
```

### Display Selected Tasks
```dart
final List<dynamic> tasksList = (booking['selectedTasks'] as List?) ?? [];
final tasks = tasksList.whereType<Map<String, dynamic>>().toList();

Column(
  children: tasks.map((taskData) {
    final serviceName = (taskData['serviceName'] as String?) ?? 'Service';
    final taskName = (taskData['taskName'] as String?) ?? 'Task';
    final price = _safeDouble(taskData['price']);
    
    return Text('$serviceName: $taskName - ₱${price.toStringAsFixed(2)}');
  }).toList(),
)
```

---

## Null-Safety Patterns

### Pattern: Safe Field Access
```dart
// DON'T:
final name = booking['name'];  ❌ Crash if null

// DO:
final name = (booking['name'] as String?) ?? 'Default';  ✅ Safe
```

### Pattern: Type-Safe Numeric Extraction
```dart
// DON'T:
final price = booking['price'] as double;  ❌ Crash if wrong type

// DO:
double _safeDouble(dynamic value) {
  if (value is double) return value;
  if (value is int) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}
```

### Pattern: Safe List Handling
```dart
// DON'T:
final items = booking['items'] as List;  ❌ Crash if null

// DO:
final items = (booking['items'] as List?) ?? [];  ✅ Safe
```

### Pattern: StreamBuilder Safety
```dart
StreamBuilder<QuerySnapshot>(
  stream: collection.snapshots(),
  builder: (context, snapshot) {
    // Check for errors first
    if (snapshot.hasError) return errorState;
    
    // Check loading
    if (snapshot.connectionState == ConnectionState.waiting) 
      return loadingState;
    
    // Safe data extraction
    final docs = snapshot.data?.docs ?? [];
    if (docs.isEmpty) return emptyState;
    
    // Process with null guards
    return buildList(docs);
  },
)
```

---

## Common Errors & Fixes

### ❌ "The left operand can't be null"
```dart
// Wrong:
'name': (_nameController.text.trim().isEmpty ?? false)

// Right:
'name': _nameController.text.trim().isEmpty ? 'Default' : _nameController.text.trim()
```

### ❌ "null check operator used on null value"
```dart
// Wrong:
final docs = snapshot.data!.docs;

// Right:
final docs = snapshot.data?.docs ?? [];
```

### ❌ "The receiver can't be null"
```dart
// Wrong:
final name = data?['name'];  // Unnecessary ?

// Right:
final name = (data['name'] as String?) ?? 'Default';
```

### ❌ "Consider initializing it"
```dart
// Wrong:
late List<String> items;  // Never initialized

// Right:
late List<String> items;
@override
void initState() {
  items = [];  // Initialize here
  super.initState();
}
```

---

## Testing Scenarios

### Scenario 1: Normal Booking
```
1. Browse services ✓
2. See modular checklist ✓
3. Select 3 tasks ✓
4. Total updates: ₱450 ✓
5. Fill details ✓
6. Schedule ✓
7. Confirm displayed ✓
8. Appears in Tracking ✓
```

### Scenario 2: Edge Case - No Tasks
```
1. Try to book with 0 tasks
2. Warning: "Select at least one task" ✓
3. Button disabled ✓
4. No booking created ✓
```

### Scenario 3: Missing Data - Corrupt Service
```
1. Firestore has service with null fields
2. App fetches: `if (serviceData == null) continue;` ✓
3. Skipped gracefully ✓
4. Other services still load ✓
```

### Scenario 4: Type Mismatch
```
1. Price stored as String instead of double
2. `_safeDouble()` catches and converts ✓
3. Display shows: ₱100.50 ✓
```

---

## Performance Tips

✅ **DO:**
- Use `.where()` to filter early
- Cache field values instead of repeated access
- Use `StreamBuilder` for real-time updates
- Implement null checks before processing

❌ **DON'T:**
- Force unwrap: `data['field']!`
- Ignore null: `data['field'] as String`
- Redundant checks: `if (x != null) { if (x != null) ... }`
- Process null values: always have a default

---

## Files Changed Summary

| File | Changes | Lines |
|------|---------|-------|
| `multi_service_booking_screen.dart` | Complete rewrite: services → modular tasks | 400-500 |
| `booking_details_screen.dart` | Shows selected tasks instead of service | 280+ |
| `add_service_screen.dart` | Generate NEW schema, backward compatible | 150+ |
| `customer_home.dart` | Transaction history displays tasks | 100+ |
| `service_list_screen.dart` | Added null-safety helpers | 50+ |

---

## Deployment Steps

```bash
1. flutter clean
2. flutter pub get
3. flutter analyze          # Should show 0 issues
4. flutter build apk --release
5. Test on device
6. Follow FIRESTORE_DATA_PURGE_GUIDE.md
7. Deploy to Play Store
```

---

## Support

📖 **Full Documentation:** `NULL_SAFETY_IMPLEMENTATION_SUMMARY.md`
🧹 **Data Purge Guide:** `FIRESTORE_DATA_PURGE_GUIDE.md`
🆘 **Troubleshooting:** Both docs have extensive sections

---

**✅ Ready for Production!**
