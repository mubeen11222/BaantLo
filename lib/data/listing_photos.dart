/// Local examples are display-only. Never send them to the storage service.
const _legacyPhotos = {
  'assets/dig.jpg',
  'assets/drill.jpeg',
  'assets/headphones.jpg',
  'assets/ladder.jpeg',
  'assets/citycar.jpeg',
};

List<String> ownerPhotos(Iterable<String> urls) => [
  for (final src in urls.map((url) => url.trim()))
    if (src.isNotEmpty && !_legacyPhotos.contains(src) && !src.startsWith('assets/listings/')) src,
];

/// Match specific catalogue entries only. A different camera or drill gets
/// its own upload or an icon, never another model's photograph.
String? referencePhoto(String title, String category) {
  final name = title.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  return switch ((category, name)) {
    ('devices', 'gopro hero 11' || 'gopro hero 11 action cam') => 'gopro',
    ('devices', 'canon eos dslr + 50mm lens') => 'canon',
    ('cars', 'honda cg 125 bike') => 'motorcycle',
    ('cars', 'honda city 2022 automatic') => 'citycar',
    ('tools', 'bosch cordless drill kit') => 'drill',
    ('tools', 'high-pressure car washer') => 'washer',
    ('audio', 'sony wh-1000xm5 headphones') => 'headphones',
    ('audio', 'epson full hd projector') => 'projector',
    ('camping', '4-person waterproof tent') => 'tent',
    ('camping', 'mountain bike (21-speed)') => 'bike',
    ('ladders', '12ft aluminum extension ladder') => 'ladder',
    ('ladders', 'carpet steam cleaner') => 'cleaner',
    _ => null,
  };
}

String photoAsset(String key) => switch (key) {
  'citycar' || 'ladder' => 'assets/$key.jpeg',
  _ => 'assets/listings/$key.jpg',
};

class PhotoCredit {
  final String author;
  final String source;
  final String license;
  const PhotoCredit(this.author, this.source, this.license);

  String get attribution => switch (license) {
    '' => '$author · Public domain (via Wikimedia Commons)',
    'Unsplash' => '$author · Unsplash License\nhttps://unsplash.com/license',
    _ => '$author / CC BY-SA ${license.replaceAll('/ca', ' CA')} (via Wikimedia Commons)\nhttps://creativecommons.org/licenses/by-sa/$license/',
  };
}

const photoCredits = {
  'gopro': PhotoCredit('Benlisquare', 'https://commons.wikimedia.org/wiki/File:GoPro_Hero_8_Black_and_Hero_11_Black.JPG', '4.0'),
  'canon': PhotoCredit('A. Kniesel', 'https://commons.wikimedia.org/wiki/File:Canon_EOS_30D_-_50mm_-_front.jpg', '3.0'),
  'washer': PhotoCredit('Alfred Kärcher GmbH & Co. KG', 'https://commons.wikimedia.org/wiki/File:Kaercher_hochdruckreiniger.jpg', ''),
  'projector': PhotoCredit('© Raimond Spekking', 'https://commons.wikimedia.org/wiki/File:Epson_EB-U04-5357.jpg', '4.0'),
  'cleaner': PhotoCredit('Ingolfson', 'https://commons.wikimedia.org/wiki/File:Carpet_Cleaning_Machine_Rug_Doctor.jpg', ''),
  'drill': PhotoCredit('Luigi Zanasi', 'https://commons.wikimedia.org/wiki/File:Bosch_cordless_Battdrill_14.4V_blue_series.jpg', '2.0/ca'),
  'headphones': PhotoCredit('Kofi Nartey', 'https://unsplash.com/photos/black-headphones-and-glasses-on-a-light-background-SHEUuUAZrDE', 'Unsplash'),
  'motorcycle': PhotoCredit('Atta ur Rehman wolf', 'https://commons.wikimedia.org/wiki/File:Honda_cg_125.jpg', '4.0'),
  'tent': PhotoCredit('Paste at English Wikipedia', 'https://commons.wikimedia.org/wiki/File:Dome_tent.JPG', '3.0'),
  'bike': PhotoCredit('Victorvandenberg', 'https://commons.wikimedia.org/wiki/File:HardtailMountainBike_2010_Specialized_Rockhopper.jpg', '3.0'),
};
