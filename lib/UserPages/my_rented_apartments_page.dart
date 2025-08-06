import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MyRentedApartmentsPage extends StatefulWidget {
  const MyRentedApartmentsPage({super.key});

  @override
  State<MyRentedApartmentsPage> createState() => _MyBookedPropertiesPageState();
}

class _MyBookedPropertiesPageState extends State<MyRentedApartmentsPage> {
  String? userId; // make it nullable
  bool isLoading = true;
  Query? bookingQuery;


  @override
  void initState() {
    super.initState();
    loadUserData();
  }

  Future<void> loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userDataString = prefs.getString('userData');

    if (userDataString != null) {
      try {
        final Map<String, dynamic> userData = jsonDecode(userDataString);
        final id = userData['id']?.toString().trim();
        if (id != null && id.isNotEmpty) {
          setState(() {
            userId = id;
            bookingQuery = FirebaseFirestore.instance
                .collection('bookings')
                .where('userid', isEqualTo: userId);
            isLoading = false; // ✅ Only after query is set
          });
        } else {
          setState(() => isLoading = false);
        }
      } catch (e) {
        print("Error parsing stored user data: $e");
        setState(() => isLoading = false);
      }
    } else {
      setState(() => isLoading = false);
    }
  }



  Future<void> _cancelBooking(String bookingId, String propertyId) async {
    try {
      await FirebaseFirestore.instance.collection('bookings').doc(bookingId).delete();
      await FirebaseFirestore.instance.collection('properties').doc(propertyId).update({
        'status': 'For Rent',
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Booking cancelled successfully.")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error cancelling booking: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: Colors.deepPurple)),
      );
    }

    // No need to check `!isLoading` again
    return Scaffold(
      appBar: AppBar(
        title: const Text("My Booked Properties"),
        backgroundColor: Colors.deepPurple,
        centerTitle: true,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: bookingQuery!.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.deepPurple),
            );
          }

          if (snapshot.hasError || !snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text("You have not booked any properties."),
            );
          }

          final bookings = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: bookings.length,
            itemBuilder: (context, index) {
              final bookingData = bookings[index].data() as Map<String, dynamic>;
              final bookingId = bookings[index].id;

              // You can continue rendering booking cards from here
              return FutureBuilder<Map<String, dynamic>>(
                future: _fetchUserAndPropertyInfo(bookingData),
                builder: (context, snapshot) {
                  final userData = snapshot.data?['user'] ?? {};
                  final propertyData = snapshot.data?['property'] ?? {};

                  final createdAt = bookingData['createdAt'] is Timestamp
                      ? (bookingData['createdAt'] as Timestamp).toDate()
                      : DateTime.now();

                  return Card(
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.house,
                                color: Colors.deepPurple, size: 32),
                            title: Text(
                              propertyData['name'] ?? "Property Name",
                              style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.deepPurple),
                            ),
                            subtitle: Text(
                              "Booked on: ${DateFormat('MMM d, yyyy').format(createdAt)}",
                              style: TextStyle(color: Colors.deepPurple.shade300),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text("Booker Name: ${userData['firstName'] ?? ''} ${userData['lastName'] ?? ''}"),
                          Text("Booker Address: ${userData['address'] ?? 'N/A'}"),
                          const SizedBox(height: 8),
                          Text("Price: \$${propertyData['price'] ?? '0'}"),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red.shade600,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.cancel),
                              label: const Text("Cancel Booking"),
                              onPressed: () {
                                _cancelBooking(bookingId, bookingData['propertyid']);
                              },
                            ),
                          )
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }


  // @override
  // Widget build(BuildContext context) {
  //   final bookingQuery = FirebaseFirestore.instance
  //       .collection('bookings')
  //       .where('userid', isEqualTo: userId);
  //
  //   return Scaffold(
  //     appBar: AppBar(
  //       title: const Text("My Booked Properties"),
  //       backgroundColor: Colors.deepPurple,
  //       centerTitle: true,
  //       foregroundColor: Colors.white,
  //     ),
  //     body: StreamBuilder<QuerySnapshot>(
  //       stream: bookingQuery.snapshots(),
  //       builder: (context, snapshot) {
  //         if (snapshot.connectionState == ConnectionState.waiting) {
  //           return const Center(child: CircularProgressIndicator(color: Colors.deepPurple));
  //         }
  //
  //         print(snapshot.data!.docs.length);
  //         if (snapshot.hasError || !snapshot.hasData || snapshot.data!.docs.isEmpty) {
  //           print(userId);
  //           print("userId: >$userId<");
  //           print(snapshot.hasError);
  //           print(snapshot.data!.docs.isEmpty);
  //           return const Center(child: Text("You have not booked any properties."));
  //         }
  //
  //
  //         final bookings = snapshot.data!.docs;
  //
  //         return ListView.builder(
  //           padding: const EdgeInsets.all(16),
  //           itemCount: bookings.length,
  //           itemBuilder: (context, index) {
  //             final bookingData = bookings[index].data() as Map<String, dynamic>;
  //             final bookingId = bookings[index].id;
  //
  //             final createdAt = bookingData['createdAt'] is Timestamp
  //                 ? (bookingData['createdAt'] as Timestamp).toDate()
  //                 : DateTime.now();
  //
  //             return FutureBuilder<Map<String, dynamic>>(
  //               future: _fetchUserAndPropertyInfo(bookingData),
  //               builder: (context, snapshot) {
  //                 final userData = snapshot.data?['user'] ?? {};
  //                 final propertyData = snapshot.data?['property'] ?? {};
  //
  //                 return Card(
  //                   elevation: 3,
  //                   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  //                   margin: const EdgeInsets.only(bottom: 16),
  //                   child: Padding(
  //                     padding: const EdgeInsets.all(16),
  //                     child: Column(
  //                       crossAxisAlignment: CrossAxisAlignment.start,
  //                       children: [
  //                         ListTile(
  //                           contentPadding: EdgeInsets.zero,
  //                           leading: const Icon(Icons.house, color: Colors.deepPurple, size: 32),
  //                           title: Text(
  //                             propertyData['name'] ?? "Property Name",
  //                             style: const TextStyle(
  //                                 fontSize: 18,
  //                                 fontWeight: FontWeight.bold,
  //                                 color: Colors.deepPurple),
  //                           ),
  //                           subtitle: Text(
  //                             "Booked on: ${DateFormat('MMM d, yyyy').format(createdAt)}",
  //                             style: TextStyle(color: Colors.deepPurple.shade300),
  //                           ),
  //                         ),
  //                         const SizedBox(height: 8),
  //                         Text("Booker Name: ${userData['firstName'] ?? ''} ${userData['lastName'] ?? ''}"),
  //                         Text("Booker Address: ${userData['address'] ?? 'N/A'}"),
  //                         const SizedBox(height: 8),
  //                         Text("Price: \$${propertyData['price'] ?? '0'}"),
  //                         const SizedBox(height: 8),
  //                         Align(
  //                           alignment: Alignment.centerRight,
  //                           child: ElevatedButton.icon(
  //                             style: ElevatedButton.styleFrom(
  //                               backgroundColor: Colors.red.shade600,
  //                               foregroundColor: Colors.white,
  //                               shape: RoundedRectangleBorder(
  //                                 borderRadius: BorderRadius.circular(12),
  //                               ),
  //                             ),
  //                             icon: const Icon(Icons.cancel),
  //                             label: const Text("Cancel Booking"),
  //                             onPressed: () {
  //                               _cancelBooking(bookingId, bookingData['propertyid']);
  //                             },
  //                           ),
  //                         )
  //                       ],
  //                     ),
  //                   ),
  //                 );
  //               },
  //             );
  //           },
  //         );
  //       },
  //     ),
  //   );
  // }

  Future<Map<String, dynamic>> _fetchUserAndPropertyInfo(Map<String, dynamic> bookingData) async {
    final userId = bookingData['userid'];
    final propertyId = bookingData['propertyid'];

    final userSnap = await FirebaseFirestore.instance.collection('users').doc(userId).get();
    final propertySnap = await FirebaseFirestore.instance.collection('properties').doc(propertyId).get();

    return {
      'user': userSnap.data() ?? {},
      'property': propertySnap.data() ?? {},
    };
  }
}
