# Firestore Data Purge Instructions
## CRITICAL: Manual Cleanup Required Before Testing

### Step 1: Delete ALL Services Collection Documents

**Why:** Old data with null values, missing "checklist" fields, or incorrect schema is causing crashes. We need a CLEAN database.

**Action:**
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project: **carwash_app**
3. Navigate to **Firestore Database**
4. Find collection: **`services`**
5. **Select ALL documents** (click checkbox at top)
6. **Delete all** documents

**Expected Result:** `services` collection is now EMPTY ✅

---

### Step 2: Delete ALL Bookings Collection Documents

**Why:** Bookings reference services. Clean database requires both cleaned.

**Action:**
1. In Firestore, find collection: **`bookings`**
2. **Select ALL documents**
3. **Delete all** documents

**Expected Result:** `bookings` collection is now EMPTY ✅

---

### Step 3: Verify Collections Exist (Empty)

After deletion, verify both collections still exist but are empty:

```
collections/
├── services/          ← Should be EMPTY (0 documents)
├── bookings/          ← Should be EMPTY (0 documents)
└── users/             ← Keep as-is (contains auth users)
```

---

## After Purge: New Schema Rules

### Service Document (NEW - NEVER NULL)
```json
{
  "serviceName": "Premium Wash",
  "serviceDescription": "Complete exterior wash",
  "providerId": "owner-uid",
  "checklist": [
    {
      "task": "Exterior Wash",
      "price": 500.0
    },
    {
      "task": "Interior Vacuum",
      "price": 150.0
    }
  ],
  "totalPrice": 650.0,
  "isAvailable": true,
  "rating": 4.5,
  "duration": 45,
  "imageType": "sedan"
}
```

**RULES:**
- ✅ `checklist` is ALWAYS an array (never null)
- ✅ Each checklist item has `task` (string) and `price` (number)
- ✅ No field is left null/undefined
- ✅ Default values: `isAvailable: true`, `rating: 4.5`, `duration: 45`

### Booking Document (NEW - NEVER NULL)
```json
{
  "userId": "customer-uid",
  "providerId": "owner-uid",
  "serviceName": "Premium Wash",
  "selectedTasks": [
    {
      "taskIndex": 0,
      "task": "Exterior Wash",
      "price": 500.0
    }
  ],
  "totalAmount": 500.0,
  "date": "2026-04-15",
  "time": "14:30",
  "location": "123 Main St",
  "status": "pending",
  "customerName": "John Doe",
  "customerEmail": "john@example.com"
}
```

**RULES:**
- ✅ `selectedTasks` is ALWAYS an array of chosen tasks only
- ✅ Never contains null or empty values
- ✅ All required fields present on save

---

## Testing After Purge

Once database is clean:
1. Start fresh - create new service as owner
2. Verify data saves with correct schema
3. Browse as customer
4. Book service with new modular picker
5. No null crashes! ✅

---

**Status:** Ready for implementation once database is cleaned.
