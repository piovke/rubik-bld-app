class LetterPairEntry {
  const LetterPairEntry({
    required this.pair,
    required this.word,
    this.note = '',
  });

  final String pair; // e.g. 'QU'
  final String word; // e.g. 'Quad'
  final String note; // optional vivid image description

  bool get isFilled => word.trim().isNotEmpty;

  LetterPairEntry copyWith({String? word, String? note}) => LetterPairEntry(
        pair: pair,
        word: word ?? this.word,
        note: note ?? this.note,
      );

  Map<String, dynamic> toJson() => {
        'pair': pair,
        'word': word,
        'note': note,
      };

  factory LetterPairEntry.fromJson(Map<String, dynamic> json) =>
      LetterPairEntry(
        pair: json['pair'] as String,
        word: json['word'] as String? ?? '',
        note: json['note'] as String? ?? '',
      );
}
