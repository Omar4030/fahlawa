import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/category_model.dart';
import '../models/question_model.dart';

class FirebaseService {
  FirebaseService._();
  static final FirebaseService instance = FirebaseService._();

  final _db = FirebaseFirestore.instance;

  // ── Categories ──────────────────────────────────────────────────────────────

  Future<List<CategoryModel>> getCategories() async {
    final snap = await _db
        .collection('categories')
        .orderBy('order')
        .get();
    return snap.docs.map(CategoryModel.fromDoc).toList();
  }

  Stream<List<CategoryModel>> watchCategories() {
    return _db
        .collection('categories')
        .orderBy('order')
        .snapshots()
        .map((snap) => snap.docs.map(CategoryModel.fromDoc).toList());
  }

  // ── Questions ────────────────────────────────────────────────────────────────

  Future<List<QuestionModel>> getQuestions(String categoryId) async {
    final snap = await _db
        .collection('categories')
        .doc(categoryId)
        .collection('questions')
        .orderBy('points')
        .get();
    return snap.docs.map(QuestionModel.fromDoc).toList();
  }

  // Returns one random question from the top-level "final_questions" collection.
  Future<QuestionModel?> getFinalQuestion({List<String> excludeIds = const []}) async {
    final snap = await _db.collection('final_questions').get();
    final available = snap.docs.where((d) => !excludeIds.contains(d.id)).toList();
    if (available.isEmpty) return null;
    available.shuffle();
    return QuestionModel.fromDoc(available.first);
  }

  // Returns one random unanswered question for a given category, team, and point value.
  // teamNumber: 1 or 2 — matches the "team" field on the Firestore question document.
  // Valid point values: 200 / 400 / 600.
  Future<QuestionModel?> getQuestion({
    required String categoryId,
    required int points,
    required int teamNumber,
    List<String> excludeIds = const [],
  }) async {
    final snap = await _db
        .collection('categories')
        .doc(categoryId)
        .collection('questions')
        .where('team', isEqualTo: teamNumber)
        .where('points', isEqualTo: points)
        .get();

    final available = snap.docs
        .where((d) => !excludeIds.contains(d.id))
        .toList();

    if (available.isEmpty) return null;
    available.shuffle();
    return QuestionModel.fromDoc(available.first);
  }
}
