import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PropertyDetailPage extends StatefulWidget {
  final String propertyId;

  const PropertyDetailPage({required this.propertyId, Key? key}) : super(key: key);

  @override
  State<PropertyDetailPage> createState() => _PropertyDetailPageState();
}

class _PropertyDetailPageState extends State<PropertyDetailPage> {
  final db = FirebaseFirestore.instance;
  final TextEditingController _reviewController = TextEditingController();
  int _selectedRating = 0;

  Future<String?> _getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final userDataString = prefs.getString('userData');

    if (userDataString != null) {
      try {
        final Map<String, dynamic> userData = jsonDecode(userDataString);
        return userData['id']?.toString().trim();
      } catch (e) {
        print("Error decoding user data: $e");
      }
    }
    return null;
  }

  Future<void> _submitReview() async {
    // final userId = await _getUserId();
    //
    // if (userId == null || userId.isEmpty) {
    //   ScaffoldMessenger.of(context).showSnackBar(
    //     SnackBar(content: Text("You must be logged in to submit a review")),
    //   );
    //   return;
    // }
    if (_selectedRating == 0 || _reviewController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please select a rating and enter a review")),
      );
      return;
    }

    await db.collection('Review').add({
      'propertyid': widget.propertyId,
      // 'userid': userId,
      'rating': _selectedRating,
      'reviewtext': _reviewController.text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    _reviewController.clear();
    setState(() => _selectedRating = 0);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Review submitted!")),
    );
  }

  Widget _buildRatingStars() {
    return Row(
      children: List.generate(5, (index) {
        return IconButton(
          icon: Icon(
            Icons.star,
            color: index < _selectedRating ? Colors.amber : Colors.grey,
          ),
          onPressed: () {
            setState(() {
              _selectedRating = index + 1;
            });
          },
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Property Details")),
      body: FutureBuilder<DocumentSnapshot>(
        future: db.collection('properties').doc(widget.propertyId).get(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text("Error loading property"));
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return Center(child: Text("Property not found"));
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;

          return SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (data['image'] != null && data['image'] is List)
                  ApartmentImageCarousel(images: List<String>.from(data['image'])),
                SizedBox(height: 16),
                Text(data['name'] ?? '', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                SizedBox(height: 8),
                Text("Beds: ${data['beds']} | Baths: ${data['baths']} | Sqft: ${data['sqft']}"),
                SizedBox(height: 8),
                Text("Address: ${data['address']}"),
                SizedBox(height: 8),
                Text("Description: ${data['desc']}"),
                SizedBox(height: 8),
                Text(
                  "Status: ${data['status']}",
                  style: TextStyle(
                    color: data['status'] == 'Rented' ? Colors.red : Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 20),

                // BOOKING BUTTON
                if (data['status'] == 'For Rent')
                  Center(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final userId = await _getUserId();
                        if (userId == null || userId.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("User not logged in")),
                          );
                          return;
                        }

                        await db.collection('bookings').add({
                          'propertyid': widget.propertyId,
                          'userid': userId,
                          'createdAt': FieldValue.serverTimestamp(),
                        });

                        await db.collection('properties').doc(widget.propertyId).update({
                          'status': 'Rented',
                        });

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text("Booking successful!")),
                        );

                        Navigator.pop(context);
                      },
                      icon: Icon(Icons.lock_open),
                      label: Text("Book Now"),
                    ),
                  ),

                Divider(height: 40),
                Text("Reviews", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),

                // SHOW REVIEWS
                StreamBuilder<QuerySnapshot>(
                  stream: db
                      .collection('Review')
                      .where('propertyid', isEqualTo: widget.propertyId)
                      // .orderBy('createdAt', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return Center(child: CircularProgressIndicator());
                    final reviews = snapshot.data!.docs;

                    if (reviews.isEmpty) {
                      return Text("No reviews yet.");
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      physics: NeverScrollableScrollPhysics(),
                      itemCount: reviews.length,
                      itemBuilder: (context, index) {
                        final review = reviews[index].data() as Map<String, dynamic>;
                        return ListTile(
                          leading: Text("⭐" * (review['rating'] ?? 0)),
                          title: Text(review['reviewtext'] ?? ''),
                        );
                      },
                    );
                  },
                ),

                SizedBox(height: 20),
                Text("Leave a Review", style: TextStyle(fontWeight: FontWeight.bold)),
                _buildRatingStars(),
                TextField(
                  controller: _reviewController,
                  decoration: InputDecoration(
                    hintText: "Write your review here...",
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                SizedBox(height: 10),
                ElevatedButton(
                  onPressed: _submitReview,
                  child: Text("Submit Review"),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// Existing carousel widget
class ApartmentImageCarousel extends StatefulWidget {
  final List<String> images;
  const ApartmentImageCarousel({Key? key, required this.images}) : super(key: key);
  @override
  State<ApartmentImageCarousel> createState() => _ApartmentImageCarouselState();
}

class _ApartmentImageCarouselState extends State<ApartmentImageCarousel> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  String _buildFullUrl(String path) {
    if (path.startsWith('http')) return path;
    return 'https://homeradar.netlify.app/$path';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          // height: 180,
          height: 200,
          width: double.infinity,
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.images.length,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (context, index) {
              final imageUrl = _buildFullUrl(widget.images[index]);
              return Image.network(
                imageUrl,
                // fit: BoxFit.contain,
                // width: double.infinity,
                fit: BoxFit.contain, // Fills the container
                width: double.infinity,
                height: double.infinity, // Takes all height from parent
                errorBuilder: (_, __, ___) => Icon(Icons.broken_image, size: 50),
              );
            },
          ),
        ),
        SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.images.length, (index) {
            return AnimatedContainer(
              duration: Duration(milliseconds: 300),
              margin: EdgeInsets.symmetric(horizontal: 4),
              width: _currentPage == index ? 12 : 8,
              height: _currentPage == index ? 12 : 8,
              decoration: BoxDecoration(
                color: _currentPage == index ? Colors.blue : Colors.grey,
                shape: BoxShape.circle,
              ),
            );
          }),
        ),
      ],
    );
  }
}
