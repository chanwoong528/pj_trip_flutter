import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:pj_trip/constant/constant.dart';
import 'package:pj_trip/screens/screen_travel.dart';

class HomeCarousel extends StatelessWidget {
  HomeCarousel({super.key, this.onPageChanged});

  final Function(String imagePath)? onPageChanged;
  final CarouselController carouselController = CarouselController();

  final List<Map<String, dynamic>> representativeTravels =
      REPRESENTATIVE_TRAVEL_NAME;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 200, // 명확한 높이 제약 추가
          child: CarouselSlider(
            items: representativeTravels
                .where((e) => e['image'] != null) // null 체크 추가
                .map(
                  (e) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 5.0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10.0),
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ScreenTravelHook(
                                travelName: e['name'],
                                initialLat: e['latitude'],
                                initialLng: e['longitude'],
                              ),
                            ),
                          );
                        },
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              e['image'],
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  color: Colors.grey[300],
                                  child: const Icon(Icons.error),
                                );
                              },
                            ),
                            Positioned(
                              bottom: 0,
                              left: 0,
                              right: 0,
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: [
                                      Colors.black.withValues(
                                        alpha: 0.9,
                                      ), // Darker bottom
                                      Colors.transparent,
                                    ],
                                    stops: const [0.0, 0.8], // Smoother fade
                                  ),
                                ),
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  40,
                                  20,
                                  20,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      e['name'] ?? '',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 24.0, // Larger font
                                        fontWeight: FontWeight.bold,
                                        shadows: [
                                          Shadow(
                                            offset: Offset(0, 2),
                                            blurRadius: 4.0,
                                            color: Colors.black54,
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (e['englishName'] != null)
                                      Text(
                                        e['englishName'],
                                        style: TextStyle(
                                          color: Colors.white.withValues(
                                            alpha: 0.9,
                                          ),
                                          fontSize: 16.0,
                                          shadows: const [
                                            Shadow(
                                              offset: Offset(0, 1),
                                              blurRadius: 2.0,
                                              color: Colors.black54,
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
            options: CarouselOptions(
              autoPlay: true,
              autoPlayInterval: const Duration(seconds: 3),
              autoPlayAnimationDuration: const Duration(milliseconds: 800),
              autoPlayCurve: Curves.fastOutSlowIn,
              enlargeCenterPage: true,
              viewportFraction: 0.8,
              height: 200, // CarouselOptions에도 높이 추가
              onPageChanged: (index, reason) {
                if (onPageChanged != null) {
                  final image = representativeTravels[index]['image'];
                  if (image != null) {
                    onPageChanged!(image);
                  }
                }
              },
            ),
          ),
        ),
      ],
    );
  }
}
