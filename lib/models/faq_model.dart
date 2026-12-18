// faq_model.dart
class FAQ {
  final String id;
  final String name;
  final String description;
  final List<FAQItem> faqs;

  FAQ({
    required this.id,
    required this.name,
    required this.description,
    required this.faqs,
  });

  factory FAQ.fromJson(Map<String, dynamic> json) {
    final rawFaqs = (json['faqs'] as List?) ?? [];
    final faqItems = rawFaqs
        .whereType<Map<String, dynamic>>()
        .map((item) => FAQItem.fromJson(item))
        .toList();

    return FAQ(
      id: (json['_id'] ?? '').toString(),
      name: (json['name'] ?? 'General').toString(),
      description: (json['description'] ?? '').toString(),
      faqs: faqItems,
    );
  }
}

class FAQItem {
  final String id;
  final String question;
  final String answer;

  FAQItem({
    required this.id,
    required this.question,
    required this.answer,
  });

  factory FAQItem.fromJson(Map<String, dynamic> json) {
    return FAQItem(
      id: (json['_id'] ?? '').toString(),
      question: (json['question'] ?? '').toString(),
      answer: (json['answer'] ?? '').toString(),
    );
  }
}
