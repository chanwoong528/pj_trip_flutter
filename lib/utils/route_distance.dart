/// 동선 화면과 코스 미리보기의 직선거리 표기.
String routeDistance(double meters) => meters < 1000
    ? '${meters.round()} m'
    : '${(meters / 1000).toStringAsFixed(2)} km';
