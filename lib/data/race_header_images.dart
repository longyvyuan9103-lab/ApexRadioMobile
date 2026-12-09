/// Official Formula 1 race-page header images, verified 2026-12-04 and
/// extended on 2026-12-08 for the circuits of the season of 2027.
///
/// These remain remote references. Formula 1 and its licensors retain image
/// rights; the app does not relicense or redistribute the files as owned assets.
String? raceHeaderImage(String circuitId) =>
    _raceHeaderImages[circuitId] ??
    _raceHeaderImages[circuitId.replaceAll('-', '_')];

const _raceHeaderImages = <String, String>{
  'albert_park': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Australia.webp',
  'shanghai': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/China.webp',
  'suzuka': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Japan.webp',
  'miami': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Miami.webp',
  'villeneuve': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Canada.webp',
  'monaco': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Monaco.webp',
  'catalunya': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Spain.webp',
  'red_bull_ring': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Austria.webp',
  'silverstone': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Great%20Britain.webp',
  'spa': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Belgium.webp',
  'hungaroring': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Hungary.webp',
  'zandvoort': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Netherlands.webp',
  'monza': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Italy.webp',
  'madring': 'https://media.formula1.com/image/upload/t_16by9Centre/c_lfill,w_1600/q_auto/v1740000001/fom-website/2023/Spain/IFEMA_MADRID_PRENSA_005.webp',
  'baku': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Azerbaijan.webp',
  'sepang': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Malaysia.webp',
  'marina_bay': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Singapore.webp',
  'americas': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/USA.webp',
  'rodriguez': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Mexico.webp',
  'interlagos': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Brazil.webp',
  'vegas': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Las%20Vegas.webp',
  'losail': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Qatar.webp',
  'yas_marina': 'https://media.formula1.com/image/upload/ar_16:9,c_fill,g_south/c_fit,w_1600/q_auto/v1740000001/trackside-images/2025/F1_Grand_Prix_of_Abu_Dhabi/2250515124.webp',
  'bahrain': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Bahrain.webp',
  'jeddah': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Saudi_Arabia.webp',
  'portimao': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Portugal.webp',
  'istanbul': 'https://media.formula1.com/image/upload/c_lfill,w_1600/q_auto/v1740000001/content/dam/fom-website/2018-redesign-assets/Racehub%20header%20images%2016x9/Turkey.webp',
};
