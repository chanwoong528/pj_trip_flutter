import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';

import 'package:pj_trip/constant/constant.dart';

const double _carouselHeight = 200;
const Duration _autoPlayInterval = Duration(seconds: 3);
const Duration _autoPlayAnimationDuration = Duration(milliseconds: 800);

/// 대표 여행지 캐러셀. 탭하면 그 도시로 여행 만들기를 시작한다.
class HomeCarousel extends StatelessWidget {
  const HomeCarousel({
    super.key,
    required this.onTapCity,
    required this.onPageChanged,
  });

  final ValueChanged<RepresentativeCity> onTapCity;
  final ValueChanged<RepresentativeCity> onPageChanged;

  @override
  Widget build(BuildContext context) {
    return CarouselSlider(
      items: [
        for (final city in representativeCities)
          _CityCard(city: city, onTap: () => onTapCity(city)),
      ],
      options: CarouselOptions(
        height: _carouselHeight,
        autoPlay: true,
        autoPlayInterval: _autoPlayInterval,
        autoPlayAnimationDuration: _autoPlayAnimationDuration,
        autoPlayCurve: Curves.fastOutSlowIn,
        enlargeCenterPage: true,
        viewportFraction: 0.8,
        onPageChanged: (index, reason) =>
            onPageChanged(representativeCities[index]),
      ),
    );
  }
}

class _CityCard extends StatelessWidget {
  const _CityCard({required this.city, required this.onTap});

  final RepresentativeCity city;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const textShadows = [
      Shadow(offset: Offset(0, 2), blurRadius: 4, color: Colors.black54),
    ];

    return Semantics(
      button: true,
      label: '${city.name} ${city.englishName}',
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 5),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(10)),
        child: Material(
          child: Ink.image(
            image: AssetImage(city.image),
            fit: BoxFit.cover,
            child: InkWell(
              onTap: onTap,
              child: Container(
                alignment: Alignment.bottomLeft,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.center,
                    colors: [
                      Colors.black.withValues(alpha: 0.9),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      city.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        shadows: textShadows,
                      ),
                    ),
                    Text(
                      city.englishName,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 16,
                        shadows: textShadows,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
