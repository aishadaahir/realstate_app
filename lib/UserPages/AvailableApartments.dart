import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'property_detail_page.dart';

class AvailableApartmentsPage extends StatelessWidget {
  const AvailableApartmentsPage({Key? key}) : super(key: key);

  String _buildFullUrl(String path) {
    if (path.startsWith('http')) return path;
    return 'https://homeradar.netlify.app/$path';
  }

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;

    return Scaffold(
      appBar: AppBar(title: const Text("Available Apartments")),
      body: StreamBuilder<QuerySnapshot>(
        stream: db
            .collection('properties')
            .where('status', isEqualTo: 'For Rent')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
                child: Text("Error: ${snapshot.error}",
                    style: const TextStyle(color: Colors.red)));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final apartments = snapshot.data!.docs;
          if (apartments.isEmpty) {
            return const Center(child: Text("No apartments available"));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: apartments.length,
            itemBuilder: (context, index) {
              final doc = apartments[index];
              final data = doc.data() as Map<String, dynamic>;
              final images = (data['image'] != null && data['image'] is List)
                  ? List<String>.from(data['image'])
                  : [];
              final previewImage =
              images.isNotEmpty ? _buildFullUrl(images.first) : null;

              final name = data['name'] ?? 'No description';
              final beds = data['beds']?.toString() ?? 'N/A';
              final baths = data['baths']?.toString() ?? 'N/A';
              final sqft = data['sqft']?.toString() ?? 'N/A';
              final address = data['address'] ?? 'Address not provided';

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.deepPurple.withOpacity(0.15),
                      blurRadius: 10,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: previewImage != null
                          ? Image.network(
                        previewImage,
                        width: 110,
                        height: 110,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 110,
                          height: 110,
                          color: Colors.grey[200],
                          child:
                          const Icon(Icons.image_not_supported_outlined),
                        ),
                      )
                          : Container(
                        width: 110,
                        height: 110,
                        color: Colors.grey[200],
                        child: const Icon(Icons.apartment),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 6),
                          Text("Beds: $beds | Baths: $baths | Sqft: $sqft"),
                          Text("Address: $address"),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PropertyDetailPage(
                                      propertyId: doc.id),
                                ),
                              );
                            },
                            icon: const Icon(Icons.visibility),
                            label: const Text('View Details'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurple,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}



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
          height: 200, // fixed height for all images
          width: double.infinity, // take full width
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.images.length,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (context, index) {
              final imageUrl = _buildFullUrl(widget.images[index]);

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      SizedBox.expand(
                        child: FittedBox(
                          fit: BoxFit.cover, // fills without leaving empty space
                          child: Image.network(
                            imageUrl,
                            width: 400, // resize image before fitting
                            height: 300,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(color: Colors.grey[300]),
                          ),
                        ),
                      ),
                      // Gradient overlay
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withOpacity(0.4),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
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


