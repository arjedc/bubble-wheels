import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/empty_state.dart';
import 'add_service_screen.dart';
import 'auth_screen.dart';

class ProviderHomeScreen extends StatelessWidget {
  const ProviderHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        body: SafeArea(top: false, child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock, size: 48, color: Colors.grey),
              const SizedBox(height: 16),
              const Text("Not authenticated"),
            ],
          ),
        )),
      );
    }

    final String uid = user.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text("My Services"),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const AuthScreen()),
                  (route) => false,
                );
              }
            },
            icon: const Icon(Icons.logout),
          )
        ],
      ),
      // Display services and pending bookings
      body: SafeArea(top: false, child: Column(
        children: [
          // Services Section
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('services')
                  .where('providerId', isEqualTo: uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                
                if (!snapshot.hasData || (snapshot.data?.docs.isEmpty ?? true)) {
                  return buildEmptyState("You haven't added any services yet.", Icons.handyman);
                }

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: (snapshot.data?.docs ?? []).map((doc) {
                    var data = doc.data() as Map<String, dynamic>;
                    return Card(
                      child: ListTile(
                        title: Text((data['name'] as String?) ?? (data['serviceName'] as String?) ?? 'Service'),
                        subtitle: Text("₱${(data['price'] as num?) ?? (data['totalPrice'] as num?) ?? 0}"),
                        trailing: const Icon(Icons.edit, color: Color(0xFF1976D2)),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),
          // Pending Bookings Section
          Expanded(
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    "Pending Bookings",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('bookings')
                        .where('providerId', isEqualTo: uid)
                        .where('status', isEqualTo: 'pending')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const LinearProgressIndicator();
                      final docs = snapshot.data?.docs ?? [];
                      if (docs.isEmpty) {
                        return buildEmptyState("No pending bookings.", Icons.inbox);
                      }
                      return ListView.builder(
                        shrinkWrap: true,
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          var booking = docs[index];
                          return Card(
                            margin: const EdgeInsets.all(8),
                            child: ExpansionTile(
                              leading: const Icon(Icons.person, color: Color(0xFF1976D2)),
                              title: Text(booking['serviceName']),
                              subtitle: FutureBuilder<DocumentSnapshot>(
                                future: FirebaseFirestore.instance.collection('users').doc(booking['userId']).get(),
                                builder: (context, userSnap) {
                                  if (!userSnap.hasData) return const Text("Loading Customer...");
                                  return Text("Customer: ${userSnap.data?['name'] ?? 'Unknown'}");
                                },
                              ),
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                    children: [
                                      // ACCEPT BUTTON
                                      ElevatedButton.icon(
                                        onPressed: () => booking.reference.update({'status': 'accepted'}),
                                        icon: const Icon(Icons.check),
                                        label: const Text("Accept"),
                                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                                      ),
                                      // DECLINE BUTTON
                                      ElevatedButton.icon(
                                        onPressed: () => _showDeclineDialog(context, booking.reference),
                                        icon: const Icon(Icons.close),
                                        label: const Text("Decline"),
                                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                      ),
                                    ],
                                  ),
                                )
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          // Accepted Bookings Section
          Expanded(
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    "Accepted Bookings",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('bookings')
                        .where('providerId', isEqualTo: uid)
                        .where('status', isEqualTo: 'accepted')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const LinearProgressIndicator();
                      final docs = snapshot.data?.docs ?? [];
                      if (docs.isEmpty) {
                        return buildEmptyState("No accepted bookings.", Icons.done_all);
                      }
                      return ListView.builder(
                        shrinkWrap: true,
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          var booking = docs[index];
                          
                          // Safe Date Parsing
                          DateTime date;
                          var bookingData = booking.data() as Map<String, dynamic>;
                          if (bookingData['time'] != null && bookingData['time'] is Timestamp) {
                            date = (bookingData['time'] as Timestamp).toDate();
                          } else {
                            date = DateTime.now(); // Fallback if date is missing
                          }
                          
                          return Card(
                            color: Colors.green[50],
                            child: ListTile(
                              title: Text(bookingData['serviceName'] ?? 'Service'),
                              subtitle: Text("Time: $date"),
                              trailing: IconButton(
                                icon: const Icon(Icons.done_all, color: Colors.blue),
                                onPressed: () => booking.reference.update({'status': 'completed'}),
                                tooltip: "Mark as Finished",
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      )),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF1976D2),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const AddServiceScreen()),
        ),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  void _showDeclineDialog(BuildContext context, DocumentReference ref) {
    TextEditingController reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Decline Booking"),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(hintText: "Reason (e.g., fully booked)"),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              ref.update({
                'status': 'declined',
                'declineReason': reasonController.text,
              });
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Confirm Decline"),
          ),
        ],
      ),
    );
  }
}