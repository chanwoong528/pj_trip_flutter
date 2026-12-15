// 프로젝트 루트에서 dart run tool/create_demo_backup.dart 로 실행한다.
// 앱이나 시뮬레이터를 열지 않고 예시 일정과 저장소의 도시 사진만 사용한다.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

typedef _Json = Map<String, Object?>;

Future<void> main() async {
  final file = File('build/demo-trips.zip');
  await file.parent.create(recursive: true);
  await file.writeAsBytes(createDemoBackup(DateTime.now()));
  stdout.writeln(file.absolute.path);
}

/// 로컬 달력 기준으로 부산은 항상 2일차, 파리는 날짜 미정으로 둔다.
Uint8List createDemoBackup(DateTime today) {
  final pictures = <String>[];
  String date(int offset) => DateTime.utc(
    today.year,
    today.month,
    today.day + offset,
  ).toIso8601String().split('T').first;

  _Json travel(
    String title,
    String city,
    double lat,
    double lng,
    int? offset,
    List<_Json> days,
  ) => {
    'travelName': title,
    'placeName': city,
    'lat': lat,
    'lng': lng,
    if (offset != null) 'startDate': date(offset),
    'trips': days,
  };

  _Json day(
    List<_Json> places, {
    String? journal,
    String? mood,
    String? image,
  }) {
    if (image != null) pictures.add(image);
    return {
      if (journal != null) 'journal': journal,
      if (mood != null) 'mood': mood,
      'places': [
        for (final place in places)
          {...place, if (journal != null) 'visited': true},
      ],
      'photos': [
        if (image != null)
          {'createdAt': today.toUtc().toIso8601String(), 'cover': true},
      ],
    };
  }

  _Json stop(
    String? time,
    String name,
    double lat,
    double lng,
    String category, [
    String? memo,
  ]) => {
    'provider': 'pin',
    'pinSource': 'manual_pin',
    'pinLat': lat,
    'pinLng': lng,
    'userLabel': name,
    'userCategory': category,
    'visitTime': time,
    if (memo != null) 'memo': memo,
  };

  final travels = [
    travel('부산 겨울 바다', '부산', 35.1796, 129.0756, -1, [
      day(
        [
          stop('09:30', '부산역', 35.1153, 129.0422, 'move', '2층 맞이방에서 만나기'),
          stop('10:40', '흰여울문화마을', 35.0783, 129.0440, 'sight'),
          stop('12:30', '남포동 밀면 한 그릇', 35.0983, 129.0325, 'food'),
          stop('15:00', '국제시장', 35.1013, 129.0289, 'shop'),
          stop('18:00', '자갈치시장', 35.0968, 129.0305, 'food'),
        ],
        journal: '흰여울 골목을 걷다가 파란 대문 앞에서 한참 바다를 보았다. 바람이 세서 사진마다 머리가 다 날렸다.',
        mood: 'excited',
      ),
      day([
        stop('09:00', '해운대역', 35.1636, 129.1589, 'move', '출구 앞에서 모이기'),
        stop(null, '청사포 다릿돌전망대', 35.1613, 129.1920, 'sight'),
        stop(null, '해운대해수욕장', 35.1587, 129.1604, 'sight'),
        stop(null, '미포 정거장', 35.1589, 129.1701, 'move'),
        stop('15:30', '송정 바다 카페', 35.1786, 129.1985, 'drink', '창가 자리에서 쉬어 가기'),
        stop('18:30', '광안리 야경', 35.1531, 129.1186, 'sight'),
      ]),
      day([
        stop('09:30', '동백섬 산책', 35.1541, 129.1520, 'sight'),
        stop('11:30', '민락수변공원', 35.1548, 129.1337, 'sight'),
        stop('13:00', '광안리 점심', 35.1546, 129.1218, 'food'),
        stop('16:30', '부산역 KTX', 35.1153, 129.0422, 'move', '출발 20분 전까지 도착'),
      ]),
    ]),
    travel('연말 도쿄 산책', '도쿄', 35.6812, 139.7671, 10, [
      day([
        stop('12:20', '도쿄역', 35.6812, 139.7671, 'move'),
        stop('14:00', '긴자 거리', 35.6717, 139.7651, 'shop'),
        stop('17:00', '도쿄 타워', 35.6586, 139.7454, 'sight'),
      ]),
      day([
        stop('09:30', '센소지', 35.7148, 139.7967, 'sight'),
        stop('11:30', '아사쿠사 간식', 35.7116, 139.7965, 'food'),
        stop('14:00', '스미다 공원', 35.7123, 139.8014, 'sight'),
        stop('17:30', '도쿄 스카이트리', 35.7101, 139.8107, 'sight', '일몰 시간에 맞춰 전망대'),
      ]),
      day([
        stop('10:00', '메이지 신궁', 35.6764, 139.6993, 'sight'),
        stop('12:00', '하라주쿠', 35.6702, 139.7027, 'shop'),
        stop('15:00', '오모테산도', 35.6653, 139.7124, 'drink'),
        stop('18:00', '시부야 스크램블', 35.6595, 139.7005, 'sight'),
      ]),
      day([
        stop('09:00', '쓰키지 시장', 35.6654, 139.7707, 'food'),
        stop('11:30', '도쿄역 기념품', 35.6812, 139.7671, 'shop'),
        stop('14:00', '하네다 공항', 35.5494, 139.7798, 'move'),
      ]),
    ]),
    travel('제주 동쪽 드라이브', '제주', 33.4996, 126.5312, 32, [
      day([
        stop('10:00', '제주공항', 33.5113, 126.4930, 'move', '렌터카 셔틀 타기'),
        stop('11:30', '함덕해수욕장', 33.5430, 126.6690, 'sight'),
        stop('14:00', '김녕 바다', 33.5571, 126.7597, 'sight'),
        stop('16:00', '월정리 카페', 33.5564, 126.7957, 'drink'),
      ]),
      day([
        stop('07:30', '성산일출봉', 33.4580, 126.9425, 'sight'),
        stop('10:00', '섭지코지', 33.4238, 126.9296, 'sight'),
        stop('12:00', '고기국수 점심', 33.4494, 126.9188, 'food'),
        stop('15:00', '비자림', 33.4889, 126.8105, 'sight'),
      ]),
      day([
        stop('09:30', '사려니숲길', 33.4220, 126.6260, 'sight'),
        stop('13:00', '동문시장', 33.5120, 126.5282, 'shop'),
        stop('16:30', '제주공항', 33.5113, 126.4930, 'move'),
      ]),
    ]),
    travel('파리 미술관 여행', '파리', 48.8566, 2.3522, null, [
      day([
        stop('10:00', '루브르 박물관', 48.8606, 2.3376, 'sight', '관람 예약하기'),
        stop(null, '튈르리 정원', 48.8635, 2.3275, 'sight'),
        stop(null, '오랑주리 미술관', 48.8638, 2.3227, 'sight'),
      ]),
      day([
        stop('10:00', '오르세 미술관', 48.8600, 2.3266, 'sight'),
        stop(null, '알렉상드르 3세 다리', 48.8639, 2.3136, 'sight'),
        stop(null, '에펠탑', 48.8584, 2.2945, 'sight'),
      ]),
    ]),
    travel('런던, 템스강을 따라', '런던', 51.5072, -0.1276, -47, [
      day(
        [
          stop('09:40', '웨스트민스터역', 51.5010, -0.1254, 'move'),
          stop('10:00', '빅벤', 51.5007, -0.1246, 'sight'),
          stop('11:30', '런던 아이', 51.5033, -0.1196, 'sight'),
          stop('15:00', '코벤트 가든', 51.5117, -0.1230, 'shop'),
        ],
        journal: '다리를 건너는 동안 비가 그쳤다. 구름 사이로 햇빛이 비쳐 강물이 반짝였다.',
        mood: 'calm',
        image: 'london',
      ),
      day(
        [
          stop('10:00', '세인트폴 대성당', 51.5138, -0.0984, 'sight'),
          stop('12:00', '테이트 모던', 51.5076, -0.0994, 'sight'),
          stop('15:00', '버러 마켓', 51.5055, -0.0910, 'food'),
          stop('17:00', '타워 브리지', 51.5055, -0.0754, 'sight'),
        ],
        journal: '버러 마켓에서 먹은 따뜻한 수프가 오래 기억에 남을 것 같다.',
        mood: 'happy',
      ),
    ]),
    travel('가을 서울 나들이', '서울', 37.5665, 126.978, -60, [
      day(
        [
          stop('10:30', '경복궁', 37.5796, 126.9770, 'sight'),
          stop('12:30', '서촌 점심', 37.5782, 126.9695, 'food'),
          stop('15:00', '북촌 골목', 37.5826, 126.9831, 'sight'),
          stop('17:30', '남산서울타워', 37.5512, 126.9882, 'sight'),
        ],
        journal: '오랜만에 함께 걸은 남산. 낙엽을 밟으며 다음 가을에도 다시 오자고 약속했다.',
        mood: 'happy',
        image: 'seoul',
      ),
    ]),
  ];

  final manifest = {
    'format': 'pj_trip_backup',
    'version': 2,
    'photoBackupVersion': 1,
    'exportedAt': today.toUtc().toIso8601String(),
    'travels': travels,
  };
  // 순서는 앱의 PhotoBackup과 동일하게 본문, 일차별 사진 순이다.
  final output = OutputMemoryStream();
  final encoder = ZipEncoder()..startEncode(output);
  void add(String path, Uint8List bytes) {
    encoder.add(
      ArchiveFile.bytes(path, bytes)..compression = CompressionType.none,
    );
  }

  add('backup.json', utf8.encode(jsonEncode(manifest)));
  for (final (index, image) in pictures.indexed) {
    final number = (index + 1).toString().padLeft(5, '0');
    add(
      'photos/$number.jpg',
      File('assets/images/$image.jpg').readAsBytesSync(),
    );
  }
  encoder.endEncode();
  return output.getBytes();
}
