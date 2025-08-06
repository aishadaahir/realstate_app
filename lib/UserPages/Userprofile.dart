import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:frontend/login_screen.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserProfilePage extends StatefulWidget {
  const UserProfilePage({super.key});

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> {
  final user = FirebaseAuth.instance.currentUser;
  final FirebaseFirestore db = FirebaseFirestore.instance;

  // User data fields
  String firstName = '';
  String lastName = '';
  String email = '';
  String phoneNumber = '';
  String address = '';
  String createdAt = '';
  String role = 'User';
  String userid = '';

  bool isLoading = true;
  final DateFormat formatter2 = DateFormat('dd/MM/yyyy');
  @override
  void initState() {
    super.initState();
    loadUserData();
  }

  Map<String, dynamic> convertTimestampsToString(Map<String, dynamic> data) {
    final Map<String, dynamic> newData = {};
    final DateFormat formatter = DateFormat('dd/MM/yyyy'); // day/month/year format

    data.forEach((key, value) {
      if (value is Timestamp) {
        newData[key] = formatter.format(value.toDate());
      } else {
        newData[key] = value;
      }
    });

    return newData;
  }

  // Future<void> fetchUserProfile() async {
  //   if (user == null) {
  //     WidgetsBinding.instance.addPostFrameCallback((_) {
  //       if (user == null) {
  //         Navigator.pushReplacement(...); // Navigate to login
  //       }
  //     });
  //     // // Navigate to login if no user
  //     // Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => LoginScreen()));
  //     // return;
  //   }
  //
  //   try {
  //     DocumentSnapshot userDoc = await db.collection('users').doc(user!.uid).get();
  //
  //     if (userDoc.exists) {
  //       var data = userDoc.data() as Map<String, dynamic>;
  //
  //       setState(() {
  //         firstName = data['firstName'] ?? '';
  //         lastName = data['lastName'] ?? '';
  //         email = data['email'] ?? user!.email ?? '';
  //         phoneNumber = data['phoneNumber'] ?? '';
  //         address = data['address'] ?? '';
  //         role = data['role'] ?? 'User';
  //         isLoading = false;
  //       });
  //     } else {
  //       // Document doesn't exist, fallback to Firebase Auth data
  //       setState(() {
  //         email = user!.email ?? '';
  //         isLoading = false;
  //       });
  //     }
  //   } catch (e) {
  //     print("Error fetching user profile: $e");
  //     setState(() {
  //       isLoading = false;
  //     });
  //   }
  // }

  Future<void> loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userDataString = prefs.getString('userData');

    if (userDataString != null) {
      try {
        final Map<String, dynamic> userData = jsonDecode(userDataString);

        setState(() {
          firstName = userData['firstName'] ?? '';
          lastName = userData['lastName'] ?? '';
          email = userData['email'] ?? user?.email ?? '';
          phoneNumber = userData['phoneNumber'] ?? '';
          address = userData['address'] ?? '';
          final createdAtValue = userData['createdAt'];
          if (createdAtValue is Timestamp) {
            createdAt = formatter2.format(createdAtValue.toDate()).toString();
          } else if (createdAtValue is String) {
            createdAt = formatter2.format(DateTime.parse(createdAtValue)).toString();
          }
          // createdAt = userData['createdAt'] ?? '';
          role = userData['role'] ?? 'User';
          userid = userData['id'] ?? '';
          isLoading = false;
        });
      } catch (e) {
        print("Error parsing stored user data: $e");
        fetchUserProfileFromFirestore(); // fallback to Firestore
      }
    } else {
      fetchUserProfileFromFirestore(); // no stored data, fetch from Firestore
    }
  }

  Future<void> fetchUserProfileFromFirestore() async {
    if (user == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => LoginScreen()));
      });
      return;
    }

    try {
      DocumentSnapshot userDoc = await db.collection('users').doc(user!.uid).get();

      if (userDoc.exists) {
        var data = userDoc.data() as Map<String, dynamic>;

        setState(() {
          firstName = data['firstName'] ?? '';
          lastName = data['lastName'] ?? '';
          email = data['email'] ?? user!.email ?? '';
          phoneNumber = data['phoneNumber'] ?? '';
          address = data['address'] ?? '';
          role = data['role'] ?? 'User';
          isLoading = false;
        });

        // Also save it to SharedPreferences for next time
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('userData', jsonEncode({
          'firstName': firstName,
          'lastName': lastName,
          'email': email,
          'phoneNumber': phoneNumber,
          'address': address,
          'role': role,
        }));
      } else {
        setState(() {
          email = user!.email ?? '';
          isLoading = false;
        });
      }
    } catch (e) {
      print("Error fetching user profile from Firestore: $e");
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> logout() async {
    // await FirebaseAuth.instance.signOut();
    // Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => LoginScreen()));
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('userData');  // Clear saved user data
    await FirebaseAuth.instance.signOut();
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => LoginScreen()));
  }

  Future<void> deleteAccount() async {
    bool confirm = await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Account"),
        content: const Text("Are you sure you want to delete your account? This action cannot be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Delete", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (!confirm) return;

    try {
      // Delete user bookings
      await deleteUserBookings();

      // Delete user messages
      await deleteUserMessages();

      // Delete user document in Firestore
      await db.collection('users').doc(userid).delete();

      // send delete account to admin
      await FirebaseFirestore.instance.collection('Messages').add({
        // 'userid': user?.uid,
        'userid': "",
        'subject': "deleted acount",
        'message': "user ${firstName} ${lastName} deleted the acount phone ${phoneNumber}",
        'createdAt': Timestamp.now(),
      });

      // Delete Firebase Auth user
      // await user!.delete();

      // Logout and redirect
      await logout();

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Account deleted successfully.")));
    } catch (e) {
      print("Error deleting account: $e");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to delete account: $e")));
    }
  }

  Future<void> deleteUserBookings() async {
    var bookingsQuery = await db.collection('bookings').where('userid', isEqualTo: userid).get();
    for (var doc in bookingsQuery.docs) {
      String propertyId = doc['propertyid'] ?? '';
      await db.collection('bookings').doc(doc.id).delete();
      if (propertyId.isNotEmpty) {
        try {
          await db.collection('properties').doc(propertyId).update({'status': 'For Rent'});
        } catch (e) {
          print("Failed to update property status: $e");
        }
      }
    }
  }

  Future<void> deleteUserMessages() async {
    var messagesQuery = await db.collection('Messages').where('userid', isEqualTo: userid).get();
    print(messagesQuery.docs.length);
    for (var doc in messagesQuery.docs) {
      print(doc.id);
      await db.collection('Messages').doc(doc.id).delete();
    }
  }

  Future<void> updateAccount() async {
    // Show dialog prompts for phone and address
    final fistnameController = TextEditingController(text: firstName);
    final lastnameController = TextEditingController(text: lastName);
    final emailController = TextEditingController(text: email);
    final phoneController = TextEditingController(text: phoneNumber);
    final addressController = TextEditingController(text: address);

    bool updated = await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Update Profile"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: fistnameController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: "First Name"),
            ),
            TextField(
              controller: lastnameController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: "Last Name"),
            ),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: "Email"),
            ),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: "Phone Number"),
            ),
            TextField(
              controller: addressController,
              decoration: const InputDecoration(labelText: "Address"),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Save")),
        ],
      ),
    ) ?? false;

    if (!updated) return;

    try {
      print(userid);
      await db.collection('users').doc(userid).update({
        'firstName': fistnameController.text.trim(),
        'lastName': lastnameController.text.trim(),
        'email': emailController.text.trim(),
        'phoneNumber': phoneController.text.trim(),
        'address': addressController.text.trim(),
        // 'updatedAt': FieldValue.serverTimestamp(),
      });
      // Fetch updated document
      final updatedDoc = await db.collection('users').doc(userid).get();
      final updatedData = updatedDoc.data() ?? {};

      // Add the document ID if needed
      updatedData['id'] = updatedDoc.id;

      // Convert any Timestamp fields to formatted strings
      final sanitizedData = convertTimestampsToString(updatedData);

      // Update SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('userData', jsonEncode(sanitizedData));

      setState(() {
        firstName = fistnameController.text.trim();
        lastName =  lastnameController.text.trim();
        email = emailController.text.trim();
        phoneNumber = phoneController.text.trim();
        address = addressController.text.trim();
      });

      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Profile updated successfully.")));
    } catch (e) {
      print("Error updating profile: $e");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to update profile: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final creationDate = user?.metadata.creationTime?.toLocal() ?? DateTime.now();
    final displayName = "$firstName $lastName".trim().isEmpty ? (user?.email?.split('@')[0] ?? '') : "$firstName $lastName";

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text('My Profile',style: TextStyle(color: Colors.white),),
        centerTitle: true,
        backgroundColor: Colors.deepPurple,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Profile Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.deepPurple.withOpacity(0.1),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.deepPurple[100],
                      border: Border.all(color: Colors.deepPurple, width: 3),
                    ),
                    child: const Icon(Icons.person, size: 60, color: Colors.deepPurple),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    displayName,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    email,
                    style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),

            // Account Information
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _buildInfoRow(Icons.email, 'Email', email),
                    const Divider(height: 30),
                    _buildInfoRow(Icons.phone, 'Phone', phoneNumber.isEmpty ? 'N/A' : phoneNumber),
                    const Divider(height: 30),
                    _buildInfoRow(Icons.home, 'Address', address.isEmpty ? 'N/A' : address),
                    const Divider(height: 30),
                    // _buildInfoRow(Icons.calendar_today, 'Member Since', formatter2.format(createdAt.toDate())),
                    _buildInfoRow(Icons.calendar_today, 'Member Since', '${createdAt}'),
                    const Divider(height: 30),
                    _buildInfoRow(Icons.verified_user, 'Role', role),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),

            // Buttons
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.edit),
                label: const Text('Update Profile'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: updateAccount,
              ),
            ),
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.delete_forever),
                label: const Text('Delete Account'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red[400],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: deleteAccount,
              ),
            ),
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.logout),
                label: const Text('Sign Out'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey[800],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => _showLogoutConfirmation(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, {Color? valueColor}) {
    return Row(
      children: [
        Icon(icon, color: Colors.deepPurple, size: 28),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 14, color: Colors.grey[600])),
              const SizedBox(height: 5),
              Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: valueColor ?? Colors.black)),
            ],
          ),
        ),
      ],
    );
  }

  void _showLogoutConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              logout();
            },
            child: const Text('Sign Out', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
