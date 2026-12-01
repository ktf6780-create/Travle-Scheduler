import '../models/trip_models.dart';

class DefaultTripData {
  static const List<String> packingCategories = [
    '필수품',
    '전자기기',
    '의류',
    '세면/상비약',
    '기타',
  ];

  static const List<String> phraseCategories = [
    '전체',
    '인사',
    '식당',
    '쇼핑',
    '길 찾기',
    '긴급상황',
  ];

  static List<ScheduleItem> get initialSchedules => const [
        ScheduleItem(
          id: 'sch_1',
          day: 1,
          hour: 10,
          minute: 30,
          placeName: '나리타 국제공항 (Narita Airport)',
          memo: '입국 심사 후 스이카(Suica) 카드 충전 및 나리타 익스프레스 탑승',
        ),
        ScheduleItem(
          id: 'sch_2',
          day: 1,
          hour: 13,
          minute: 30,
          placeName: '신주쿠 호텔 체크인 (Shinjuku)',
          memo: '짐 보관 후 가볍게 점심 식사',
        ),
        ScheduleItem(
          id: 'sch_3',
          day: 1,
          hour: 15,
          minute: 0,
          placeName: '시부야 스크램블 교차로 (Shibuya Crossing)',
          memo: '시부야 스카이 전망대 예약 시간 확인',
        ),
        ScheduleItem(
          id: 'sch_4',
          day: 1,
          hour: 19,
          minute: 0,
          placeName: '이치란 라멘 시부야점 (Ichiran Shibuya)',
          memo: '저녁 식사 · 현금/카드 모두 가능',
        ),
        ScheduleItem(
          id: 'sch_5',
          day: 2,
          hour: 9,
          minute: 30,
          placeName: '아사쿠사 센소지 (Senso-ji Temple)',
          memo: '나카미세 거리 구경 및 말차 아이스크림',
        ),
        ScheduleItem(
          id: 'sch_6',
          day: 2,
          hour: 13,
          minute: 0,
          placeName: '도쿄 스카이트리 (Tokyo Skytree)',
          memo: '소라마치 쇼핑몰 점심 및 기념품 구매',
        ),
        ScheduleItem(
          id: 'sch_7',
          day: 2,
          hour: 18,
          minute: 0,
          placeName: '긴자 거리 (Ginza)',
          memo: '저녁 스시 및 면세 쇼핑 (여권 지참 필수)',
        ),
        ScheduleItem(
          id: 'sch_8',
          day: 3,
          hour: 10,
          minute: 0,
          placeName: '메이지 신궁 & 하라주쿠 (Meiji Jingu)',
          memo: '아침 산책 후 오모테산도 카페 투어',
        ),
        ScheduleItem(
          id: 'sch_9',
          day: 3,
          hour: 15,
          minute: 0,
          placeName: '돈키호테 신주쿠점 (Don Quijote)',
          memo: '귀국 전 마지막 쇼핑 & 택스프리 수속',
        ),
      ];

  static List<PackingItem> get initialPackingItems => const [
        PackingItem(id: 'pack_1', category: '필수품', name: '여권 (유효기간 6개월 이상)', isChecked: true),
        PackingItem(id: 'pack_2', category: '필수품', name: '항공권 / 호텔 바우처 (비짓재팬 QR)', isChecked: true),
        PackingItem(id: 'pack_3', category: '필수품', name: '엔화 현금 & 트래블월렛/신용카드'),
        PackingItem(id: 'pack_4', category: '필수품', name: '동전지갑 (일본 동전 보관용)'),
        PackingItem(id: 'pack_5', category: '전자기기', name: '110V 돼지코 어댑터 (2개)'),
        PackingItem(id: 'pack_6', category: '전자기기', name: '보조배터리 & 충전 케이블', isChecked: true),
        PackingItem(id: 'pack_7', category: '전자기기', name: '일본 eSIM / 유심 또는 포켓와이파이'),
        PackingItem(id: 'pack_8', category: '의류', name: '편한 운동화 (많이 걷는 일정 대비)'),
        PackingItem(id: 'pack_9', category: '의류', name: '여벌 옷 & 속옷 / 양말'),
        PackingItem(id: 'pack_10', category: '의류', name: '가벼운 겉옷 및 접이식 우산'),
        PackingItem(id: 'pack_11', category: '세면/상비약', name: '소화제 / 진통제 / 대일밴드'),
        PackingItem(id: 'pack_12', category: '세면/상비약', name: '칫솔·치약 및 개인 세면도구'),
      ];

  static const List<PhraseItem> phrases = [
    // 인사 (4문장)
    PhraseItem(
      id: 'p_1',
      category: '인사',
      korean: '안녕하세요 (낮 인사)',
      japanese: 'こんにちは',
      pronunciation: '곤니치와',
    ),
    PhraseItem(
      id: 'p_2',
      category: '인사',
      korean: '감사합니다',
      japanese: 'ありがとうございます',
      pronunciation: '아리가토 고자이마스',
    ),
    PhraseItem(
      id: 'p_3',
      category: '인사',
      korean: '실례합니다 / 저기요 / 죄송합니다',
      japanese: 'すみません',
      pronunciation: '스미마센',
    ),
    PhraseItem(
      id: 'p_4',
      category: '인사',
      korean: '부탁드립니다',
      japanese: 'お願いします',
      pronunciation: '오네가이시마스',
    ),

    // 식당 (4문장)
    PhraseItem(
      id: 'p_5',
      category: '식당',
      korean: '두 명입니다',
      japanese: '二人です',
      pronunciation: '후타리데스',
    ),
    PhraseItem(
      id: 'p_6',
      category: '식당',
      korean: '한국어 메뉴판 있나요?',
      japanese: '韓国語のメニューはありますか？',
      pronunciation: '칸코쿠고노 메뉴-와 아리마스카?',
    ),
    PhraseItem(
      id: 'p_7',
      category: '식당',
      korean: '이것으로 주세요',
      japanese: 'これをください',
      pronunciation: '코레오 쿠다사이',
    ),
    PhraseItem(
      id: 'p_8',
      category: '식당',
      korean: '계산 부탁드립니다',
      japanese: 'お会計お願いします',
      pronunciation: '오카이케- 오네가이시마스',
    ),

    // 쇼핑 (4문장)
    PhraseItem(
      id: 'p_9',
      category: '쇼핑',
      korean: '이거 얼마인가요?',
      japanese: 'これはいくらですか？',
      pronunciation: '코레와 이쿠라데스카?',
    ),
    PhraseItem(
      id: 'p_10',
      category: '쇼핑',
      korean: '카드 결제 가능한가요?',
      japanese: 'クレジットカードは使えますか？',
      pronunciation: '쿠레짓토 카-도와 츠카에마스카?',
    ),
    PhraseItem(
      id: 'p_11',
      category: '쇼핑',
      korean: '면세(택스프리) 되나요?',
      japanese: '免税できますか？',
      pronunciation: '멘제- 데키마스카?',
    ),
    PhraseItem(
      id: 'p_12',
      category: '쇼핑',
      korean: '봉투 하나 주세요',
      japanese: '袋を一つください',
      pronunciation: '후쿠로오 히토츠 쿠다사이',
    ),

    // 길 찾기 (4문장)
    PhraseItem(
      id: 'p_13',
      category: '길 찾기',
      korean: '화장실이 어디인가요?',
      japanese: 'トイレはどこですか？',
      pronunciation: '토이레와 도코데스카?',
    ),
    PhraseItem(
      id: 'p_14',
      category: '길 찾기',
      korean: '역은 어디로 가면 되나요?',
      japanese: '駅はどこですか？',
      pronunciation: '에키와 도코데스카?',
    ),
    PhraseItem(
      id: 'p_15',
      category: '길 찾기',
      korean: '여기로 가주세요 (택시)',
      japanese: 'ここへ行ってください',
      pronunciation: '코코에 잇테 쿠다사이',
    ),
    PhraseItem(
      id: 'p_16',
      category: '길 찾기',
      korean: '걸어서 얼마나 걸리나요?',
      japanese: '歩いてどのくらいかかりますか？',
      pronunciation: '아루이테 도노쿠라이 카카리마스카?',
    ),

    // 긴급상황 (4문장)
    PhraseItem(
      id: 'p_17',
      category: '긴급상황',
      korean: '도와주세요!',
      japanese: '助けてください！',
      pronunciation: '타스케테 쿠다사이!',
    ),
    PhraseItem(
      id: 'p_18',
      category: '긴급상황',
      korean: '여권을 잃어버렸어요',
      japanese: 'パスポートをなくしました',
      pronunciation: '파스포-토오 나쿠시마시타',
    ),
    PhraseItem(
      id: 'p_19',
      category: '긴급상황',
      korean: '몸이 안 좋아요 / 아파요',
      japanese: '具合が悪いです',
      pronunciation: '구아이가 와루이데스',
    ),
    PhraseItem(
      id: 'p_20',
      category: '긴급상황',
      korean: '한국어 할 수 있는 분 계신가요?',
      japanese: '韓国語が話せる方はいますか？',
      pronunciation: '칸코쿠고가 하나세루 카타와 이마스카?',
    ),
  ];
}
