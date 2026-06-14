import 'package:cloud_firestore/cloud_firestore.dart';

// Run once in dev to populate Firestore with game data.
// Trigger from the home screen debug button (only in debug builds).
class SeedService {
  SeedService._();
  static final SeedService instance = SeedService._();

  final _db = FirebaseFirestore.instance;

  // ── Seed all data ────────────────────────────────────────────────────────────

  Future<void> seedAll() async {
    await _seedCategories();
    await _seedFinalQuestions();
  }

  // ── Categories + questions ───────────────────────────────────────────────────

  Future<void> _seedCategories() async {
    for (final cat in _categories) {
      final catRef = _db.collection('categories').doc(cat['id'] as String);
      await catRef.set({'name': cat['name'], 'icon': cat['icon'], 'order': cat['order']});

      final questions = cat['questions'] as List<Map<String, dynamic>>;
      for (final q in questions) {
        await catRef.collection('questions').add(q);
      }
    }
  }

  Future<void> _seedFinalQuestions() async {
    for (final q in _finalQuestions) {
      await _db.collection('final_questions').add(q);
    }
  }

  // ── Data ─────────────────────────────────────────────────────────────────────

  static const List<Map<String, dynamic>> _categories = [
    {
      'id': 'sports',
      'name': 'رياضة',
      'icon': '⚽',
      'order': 1,
      'questions': [
        // Team 1
        {'text': 'كم عدد اللاعبين في فريق كرة القدم الواحد داخل الملعب؟', 'answer': '11 لاعباً', 'points': 200, 'team': 1},
        {'text': 'من هو أكثر لاعب تسجيلاً للأهداف في تاريخ كأس العالم؟', 'answer': 'ميروسلاف كلوزه — 16 هدفاً', 'points': 400, 'team': 1},
        {'text': 'في أي مدينة أُقيمت أول دورة أولمبية حديثة عام 1896؟', 'answer': 'أثينا — اليونان', 'points': 600, 'team': 1},
        // Team 2
        {'text': 'ما هو الرياضة التي تُستخدم فيها "الريشة الطائرة"؟', 'answer': 'البادمنتون', 'points': 200, 'team': 2},
        {'text': 'كم عدد حلقات العَلَم الأولمبي؟', 'answer': '5 حلقات', 'points': 400, 'team': 2},
        {'text': 'ما اسم الملعب الرسمي لنادي برشلونة؟', 'answer': 'ملعب كامب نو', 'points': 600, 'team': 2},
      ],
    },
    {
      'id': 'history',
      'name': 'تاريخ وجغرافيا',
      'icon': '🌍',
      'order': 2,
      'questions': [
        // Team 1
        {'text': 'ما هي عاصمة المملكة العربية السعودية؟', 'answer': 'الرياض', 'points': 200, 'team': 1},
        {'text': 'من أمر ببناء الأهرامات في مصر القديمة؟', 'answer': 'الفراعنة المصريون القدماء', 'points': 400, 'team': 1},
        {'text': 'في أي عام سقطت الخلافة العثمانية رسمياً؟', 'answer': 'عام 1924م', 'points': 600, 'team': 1},
        // Team 2
        {'text': 'كم عدد قارات العالم؟', 'answer': '7 قارات', 'points': 200, 'team': 2},
        {'text': 'ما هو أطول نهر في العالم؟', 'answer': 'نهر النيل', 'points': 400, 'team': 2},
        {'text': 'ما هي الدولة الأكبر مساحةً في العالم؟', 'answer': 'روسيا', 'points': 600, 'team': 2},
      ],
    },
    {
      'id': 'science',
      'name': 'علوم وتكنولوجيا',
      'icon': '🔬',
      'order': 3,
      'questions': [
        // Team 1
        {'text': 'ما هي الوحدة الأساسية للمادة؟', 'answer': 'الذرة', 'points': 200, 'team': 1},
        {'text': 'كم تبلغ سرعة الضوء تقريباً بالكيلومتر في الثانية؟', 'answer': '300,000 كم/ثانية', 'points': 400, 'team': 1},
        {'text': 'من المخترع الذي يُنسب إليه اختراع الهاتف؟', 'answer': 'ألكسندر غراهام بيل', 'points': 600, 'team': 1},
        // Team 2
        {'text': 'ما هو الغاز الأكثر وفرةً في الغلاف الجوي للأرض؟', 'answer': 'النيتروجين (78%)', 'points': 200, 'team': 2},
        {'text': 'ما اسم أول قمر صناعي أُطلق للفضاء؟', 'answer': 'سبوتنيك 1 — 1957م', 'points': 400, 'team': 2},
        {'text': 'ما هو العنصر الكيميائي الذي يُرمز له بالرمز Au؟', 'answer': 'الذهب', 'points': 600, 'team': 2},
      ],
    },
    {
      'id': 'arts',
      'name': 'فن وترفيه',
      'icon': '🎬',
      'order': 4,
      'questions': [
        // Team 1
        {'text': 'من مؤلف مسرحية "روميو وجولييت"؟', 'answer': 'ويليام شكسبير', 'points': 200, 'team': 1},
        {'text': 'ما اسم السمكة الأصدقاء الناسية في فيلم Finding Nemo؟', 'answer': 'دوري', 'points': 400, 'team': 1},
        {'text': 'كم مرة فازت مصر ببطولة كأس الأمم الأفريقية؟', 'answer': '7 مرات', 'points': 600, 'team': 1},
        // Team 2
        {'text': 'من رسم لوحة "الموناليزا"؟', 'answer': 'ليوناردو دا فينشي', 'points': 200, 'team': 2},
        {'text': 'ما اسم الفيلم الذي فاز بأول جائزة أوسكار لأفضل فيلم عام 1928؟', 'answer': 'Wings (أجنحة)', 'points': 400, 'team': 2},
        {'text': 'أي فيلمين فازا بـ 11 جائزة أوسكار وهو رقم قياسي مشترك؟', 'answer': 'بن هور (1959) وتيتانيك (1997) وعودة الملك (2004)', 'points': 600, 'team': 2},
      ],
    },
    {
      'id': 'language',
      'name': 'لغة وأدب',
      'icon': '📚',
      'order': 5,
      'questions': [
        // Team 1
        {'text': 'كم عدد حروف الأبجدية العربية؟', 'answer': '28 حرفاً', 'points': 200, 'team': 1},
        {'text': 'من هو كاتب كتاب "البخلاء"؟', 'answer': 'الجاحظ', 'points': 400, 'team': 1},
        {'text': 'ما اسم أطول سورة في القرآن الكريم؟', 'answer': 'سورة البقرة', 'points': 600, 'team': 1},
        // Team 2
        {'text': 'ما اسم أقصر سورة في القرآن الكريم؟', 'answer': 'سورة الكوثر', 'points': 200, 'team': 2},
        {'text': 'من قال "قفا نبكِ من ذكرى حبيبٍ ومنزلِ"؟', 'answer': 'امرؤ القيس', 'points': 400, 'team': 2},
        {'text': 'كم عدد الأفعال الناقصة (كان وأخواتها) في اللغة العربية؟', 'answer': '13 فعلاً', 'points': 600, 'team': 2},
      ],
    },
    {
      'id': 'general',
      'name': 'ثقافة عامة',
      'icon': '💡',
      'order': 6,
      'questions': [
        // Team 1
        {'text': 'كم عدد ألوان قوس قزح؟', 'answer': '7 ألوان', 'points': 200, 'team': 1},
        {'text': 'من هو أول إنسان يمشي على سطح القمر؟', 'answer': 'نيل أرمسترونج — 1969م', 'points': 400, 'team': 1},
        {'text': 'ما هو أصغر بلد في العالم من حيث المساحة؟', 'answer': 'الفاتيكان', 'points': 600, 'team': 1},
        // Team 2
        {'text': 'ما هو الحيوان الأسرع بَرًّا في العالم؟', 'answer': 'الفهد', 'points': 200, 'team': 2},
        {'text': 'كم عدد أسنان الإنسان البالغ؟', 'answer': '32 سناً', 'points': 400, 'team': 2},
        {'text': 'ما هو العنصر الأكثر وفرةً في القشرة الأرضية؟', 'answer': 'الأكسجين', 'points': 600, 'team': 2},
      ],
    },
  ];

  static const List<Map<String, dynamic>> _finalQuestions = [
    {
      'text': 'ما هو أكبر كوكب في المجموعة الشمسية؟',
      'answer': 'كوكب المشتري (Jupiter)',
      'points': 0, 'team': 0,
    },
    {
      'text': 'من هو مؤسس شركة Apple؟',
      'answer': 'ستيف جوبز وستيف وزنياك ورونالد واين',
      'points': 0, 'team': 0,
    },
    {
      'text': 'كم عدد دول العالم الأعضاء في الأمم المتحدة؟',
      'answer': '193 دولة',
      'points': 0, 'team': 0,
    },
    {
      'text': 'ما هي أقدم حضارة بشرية موثقة في التاريخ؟',
      'answer': 'الحضارة السومرية في بلاد ما بين النهرين (العراق)',
      'points': 0, 'team': 0,
    },
    {
      'text': 'ما هو اسم المستعار لمنصة X الاجتماعية قبل تغيير اسمها؟',
      'answer': 'تويتر (Twitter)',
      'points': 0, 'team': 0,
    },
  ];
}
