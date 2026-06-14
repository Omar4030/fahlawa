import 'package:cloud_firestore/cloud_firestore.dart';

class QuestionModel {
  final String id;
  final String text;
  final String answer; // revealed after host taps "الإجابة"
  final int points;    // 200 / 400 / 600
  final int team;      // 1 or 2

  const QuestionModel({
    required this.id,
    required this.text,
    required this.answer,
    required this.points,
    required this.team,
  });

  factory QuestionModel.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return QuestionModel(
      id:     doc.id,
      text:   d['text']   as String,
      answer: d['answer'] as String,
      points: (d['points'] as num).toInt(),
      team:   (d['team']   as num).toInt(),
    );
  }

  Map<String, dynamic> toMap() => {
    'text':   text,
    'answer': answer,
    'points': points,
    'team':   team,
  };
}
