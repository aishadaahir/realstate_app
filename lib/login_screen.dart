
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:frontend/SignUpScreen.dart';
import 'package:frontend/UserPages/UserDashboard.dart';
import 'package:frontend/admin_pages/admin_dashboard.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';


class LoginScreen extends StatelessWidget {
  LoginScreen({super.key});

  final TextEditingController _emailcontroller = TextEditingController();
  final TextEditingController _passwordcontroller = TextEditingController();

  final String adminEmail = "admin@gmail.com";
  final String adminPassword = "admin123";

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
                decoration: const BoxDecoration(
                  color: Colors.deepPurple,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(40),
                    bottomRight: Radius.circular(40),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // GestureDetector(
                    //   onTap: () => Navigator.pop(context),
                    //   child: const Icon(Icons.arrow_back, color: Colors.white),
                    // ),
                    const SizedBox(height: 24),
                    const Text(
                      "Welcome Back!",
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Text(
                          "Don't have an account? ",
                          style: TextStyle(color: Colors.white70),
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const SignUpScreen()),
                            );
                          },
                          child: const Text(
                            "Sign up",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              decoration: TextDecoration.underline,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
         
             
              const SizedBox(height: 65),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    _buildTextField(
                      controller: _emailcontroller,
                      hintText: "Email Address",
                      icon: Icons.email,
                    ),
                    const SizedBox(height: 20),
                    _buildTextField(
                      controller: _passwordcontroller,
                      hintText: "Password",
                      icon: Icons.lock,
                      obscureText: true,
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          final email = _emailcontroller.text.trim();
                          final password = _passwordcontroller.text.trim();

                          if (email == adminEmail && password == adminPassword) {
                            // Admin login (bypass Firestore)
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(builder: (_) => AdminDashboard()),
                            );
                          }
                          else {
                            try {
                              // final querySnapshot = await FirebaseFirestore.instance
                              //     .collection('users')
                              //     .where('email', isEqualTo: email)
                              //     .where('password', isEqualTo: password)
                              //     .get();
                              //
                              // if (querySnapshot.docs.isNotEmpty) {
                              //   final userData = querySnapshot.docs[0].data();
                              //   final role = userData['role'] ?? 'user';
                              //   // Convert timestamps to strings
                              //   final sanitizedUserData = convertTimestampsToString(userData);
                              //   // Now store
                              //   final prefs = await SharedPreferences.getInstance();
                              //   await prefs.setString('userData', jsonEncode(sanitizedUserData));
                                final querySnapshot = await FirebaseFirestore.instance
                                    .collection('users')
                                    .where('email', isEqualTo: email)
                                    .where('password', isEqualTo: password)
                                    .get();

                                if (querySnapshot.docs.isNotEmpty) {
                                  final userDoc = querySnapshot.docs[0];
                                  final userData = userDoc.data();
                                  final role = userData['role'] ?? 'user';
                                  // Add the document ID to the data
                                  userData['id'] = userDoc.id;

                                  // Convert timestamps to strings (e.g. for createdAt, updatedAt)
                                  final sanitizedUserData = convertTimestampsToString(userData);
                                  // print(sanitizedUserData['createdAt']);
                                  // print(userData['createdAt']);
                                  // Store in SharedPreferences
                                  final prefs = await SharedPreferences.getInstance();
                                  await prefs.setString('userData', jsonEncode(sanitizedUserData));


                                if (role == 'user') {
                                  Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(builder: (_) => const UserDashboard()),
                                  );
                                } else {
                                  // You can add more roles here, like 'admin'
                                }
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text("Invalid email or password."),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text("Error: ${e.toString()}"),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        },

                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 4,
                          shadowColor: Colors.deepPurpleAccent,
                        ),
                        child: const Text(
                          "Sign In",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    bool obscureText = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.deepPurple.shade100),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 6,
            offset: Offset(0, 2),
          )
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        style: const TextStyle(color: Colors.black87),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: Colors.deepPurple),
          hintText: hintText,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        ),
      ),
    );
  }
}
