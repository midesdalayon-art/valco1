class OurStoryContent {
  const OurStoryContent({
    required this.title,
    required this.label,
    required this.descriptionParagraph1,
    required this.descriptionParagraph2,
    this.imagePath,
    this.imageUrl,
    required this.imageAltText,
    required this.usesDefaultImage,
  });

  final String title;
  final String label;
  final String descriptionParagraph1;
  final String descriptionParagraph2;
  final String? imagePath;
  final String? imageUrl;
  final String imageAltText;
  final bool usesDefaultImage;

  factory OurStoryContent.fromJson(Map<String, dynamic> json) {
    return OurStoryContent(
      title: json['title']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      descriptionParagraph1: json['description_paragraph_1']?.toString() ?? '',
      descriptionParagraph2: json['description_paragraph_2']?.toString() ?? '',
      imagePath: json['image_path']?.toString(),
      imageUrl: json['image_url']?.toString(),
      imageAltText: json['image_alt_text']?.toString() ?? '',
      usesDefaultImage: json['uses_default_image'] == true,
    );
  }
}
