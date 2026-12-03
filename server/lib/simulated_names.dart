import 'dart:math';

/// The nicknames simulated opponents play under (A21): made up for each
/// match from two words and sometimes a number, so a simulated opponent
/// never appears as an account that is not there.
abstract final class SimulatedNames {
  /// The longest nickname an account may have, so also the longest here.
  static const maxLength = 12;

  static const firstWords = [
    '새벽', '주말', '퇴근후', '매일', '오늘도', '내일은', '조용한', '느긋한', //
    '배고픈', '졸린', '성실한', '씩씩한', '끈질긴', '수줍은', '용감한', '행복한',
    '초보', '동네', '옆집', '운동장', '거실', '작심삼일', '근육통', '단백질',
  ];

  static const lastWords = [
    '스쿼트', '푸시업', '헬스인', '운동러', '다람쥐', '고구마', '닭가슴살', '햄스터', //
    '감자', '너구리', '호랑이', '거북이', '펭귄', '두부', '쉐이크', '아령',
    '곰돌이', '수달', '토끼', '고양이', '바나나', '계란', '만두', '코끼리',
  ];

  /// About this share of the names end with a number.
  static const numberShare = 0.35;

  static const _tries = 20;

  /// [name] as names are compared: without spaces and in lower case.
  static String key(String name) =>
      name.replaceAll(RegExp(r'\s'), '').toLowerCase();

  /// A nickname from [random] that [isTaken] does not refuse.
  static String next(Random random, {required bool Function(String) isTaken}) {
    String words() =>
        firstWords[random.nextInt(firstWords.length)] +
        lastWords[random.nextInt(lastWords.length)];
    for (var i = 0; i < _tries; i++) {
      final number = random.nextDouble() < numberShare
          ? '${1 + random.nextInt(99)}'
          : '';
      final name = '${words()}$number';
      if (!isTaken(name)) return name;
    }
    // Nearly every name is taken: count up from one until a free one.
    final base = words();
    var number = 100;
    while (number < 9999 && isTaken('$base$number')) {
      number++;
    }
    return '$base$number';
  }
}
