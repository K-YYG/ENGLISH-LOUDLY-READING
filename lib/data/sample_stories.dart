/// 샘플 동화
/// 오스카 와일드·안데르센의 옛이야기(저작권 만료)를 바탕으로
/// 아이들이 읽기 쉬운 영어로 새로 썼어요.
/// 한 부분은 30초 안에 읽을 수 있게 약 40~50단어로 나눴어요.
class SampleStory {
  const SampleStory({
    required this.title,
    required this.korean,
    required this.parts,
  });

  final String title; // 영어 제목
  final String korean; // 우리말 제목
  final List<String> parts;

  /// 제목 창·기록에 쓰는 이름 예: "The Happy Prince (1/5)"
  String partTitle(int index) => '$title (${index + 1}/${parts.length})';
}

const sampleStories = <SampleStory>[
  SampleStory(
    title: 'The Happy Prince',
    korean: '행복한 왕자',
    parts: [
      'High above the city stood a statue called the Happy Prince. '
          'He was covered in thin gold. His eyes were two shining blue jewels, '
          'and a big red ruby glowed on his sword. '
          'People looked up at him and smiled. "He looks so happy," they said.',
      'One cold night, a little swallow flew over the city. '
          'He was on his way to Egypt, where it was warm. '
          'He stopped to rest at the feet of the Happy Prince. '
          'Suddenly, a drop of water fell on him. Then another drop fell. '
          'The Prince was crying.',
      '"Why are you crying?" asked the swallow. '
          '"From up here, I can see all the sadness in my city," said the Prince. '
          '"A poor mother cannot buy food for her sick son. '
          'Little swallow, please take the ruby from my sword and give it to her."',
      'The swallow helped the Prince every day. '
          'He gave away the blue jewels and every piece of gold. '
          'Winter came, and the swallow grew weak, but he stayed with his friend. '
          "At last, the little bird died at the Prince's feet, "
          "and the Prince's heart broke in two.",
      'The people of the city did not understand. '
          'They only saw an old gray statue and a dead bird. '
          'But an angel carried the broken heart and the little swallow to heaven. '
          'There, they would sing and shine together forever.',
    ],
  ),
  SampleStory(
    title: 'The Ugly Duckling',
    korean: '미운 오리 새끼',
    parts: [
      'On a quiet farm, a mother duck sat on her eggs. '
          'One by one, the eggs cracked, and little yellow ducklings came out. '
          'But the last egg was very big. When it finally opened, '
          'out came a gray bird with a long neck. "How ugly he is!" everyone said.',
      'The other ducks laughed at him. The chickens pecked him, '
          'and the farm girl chased him away. '
          'The ugly duckling was so sad that he ran away from the farm. '
          'He lived alone by a cold lake, hiding in the tall grass.',
      'One autumn evening, he saw a group of beautiful white birds flying south. '
          'They had long, graceful necks and shining wings. '
          'The duckling watched them and felt a strange love in his heart. '
          '"I wish I could be like them," he whispered.',
      'The long winter was hard and lonely. '
          'When spring came at last, the duckling went to the lake. '
          'The beautiful white birds swam toward him. '
          'He bowed his head, but then he saw himself in the water. '
          'He was not ugly anymore. He was a swan!',
    ],
  ),
  SampleStory(
    title: "The Emperor's New Clothes",
    korean: '벌거벗은 임금님',
    parts: [
      'Long ago, there lived an emperor who loved new clothes more than anything. '
          'He changed his clothes every hour of the day. '
          'One day, two tricksters came to the city. '
          '"We can make the most wonderful cloth in the world," they said.',
      '"Our cloth is magic," they said. "Foolish people cannot see it." '
          'The emperor was excited and gave them lots of gold. '
          'The two men sat at empty looms and pretended to weave. '
          'They worked late into the night, but there was nothing there at all.',
      'The emperor sent his ministers to look at the cloth. '
          'They saw nothing, but they did not want to look foolish. '
          '"It is beautiful!" they said. Then the emperor came to see it himself. '
          'He saw nothing, too, but he said, "It is wonderful!"',
      'The emperor wore his new clothes in a big parade. '
          'All the people cheered, "What beautiful clothes!" '
          'Then a little child shouted, "But he has nothing on!" '
          'Soon everyone was laughing. '
          'The emperor felt cold and silly, but he kept walking proudly to the end.',
    ],
  ),
];

/// 제목으로 샘플 동화 본문 찾기 (전에 쓴 제목을 다시 고를 때)
String? scriptForTitle(String title) {
  for (final s in sampleStories) {
    for (var i = 0; i < s.parts.length; i++) {
      if (s.partTitle(i) == title) return s.parts[i];
    }
  }
  return null;
}
