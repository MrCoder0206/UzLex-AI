// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Uzbek (`uz`).
class AppLocalizationsUz extends AppLocalizations {
  AppLocalizationsUz([String locale = 'uz']) : super(locale);

  @override
  String get appName => 'UzLex AI';

  @override
  String get tagline => 'Konstitutsiyani anglashning aqlli yo‘li';

  @override
  String get assistant => 'Yordamchi';

  @override
  String get constitution => 'Konstitutsiya';

  @override
  String get saved => 'Saqlanganlar';

  @override
  String get settings => 'Sozlamalar';

  @override
  String get theme => 'Mavzu';

  @override
  String get themeSystem => 'Tizim sozlamasi';

  @override
  String get themeLight => 'Yorug‘';

  @override
  String get themeDark => 'Qorong‘i';

  @override
  String get language => 'Til';

  @override
  String get languageUz => 'O‘zbekcha';

  @override
  String get languageRu => 'Русский';

  @override
  String get languageEn => 'English';

  @override
  String get greeting => 'Assalomu alaykum! Men UzLex AI yordamchisiman.';

  @override
  String get assistantIntro =>
      'O‘zbekiston Respublikasi Konstitutsiyasi bo‘yicha savollaringizga javob berishga tayyorman.';

  @override
  String get assistantBadge => 'Huquqiy bilim yordamchisi';

  @override
  String get promptsTitle => 'Nimadan boshlaymiz?';

  @override
  String get promptRights => 'Mening asosiy huquqlarim nimalardan iborat?';

  @override
  String get promptEducation =>
      'Ta’lim olish huquqi qaysi moddada belgilangan?';

  @override
  String get promptDuties => 'Fuqarolarning majburiyatlari haqida tushuntir.';

  @override
  String get promptWork =>
      'Konstitutsiyada mehnat huquqi qanday kafolatlangan?';

  @override
  String get chatHint => 'Savolingizni yozing…';

  @override
  String get send => 'Yuborish';

  @override
  String get voice => 'Ovozli kiritish';

  @override
  String get voiceUnavailable => 'Ovozli kiritish keyingi bosqichda ulanadi.';

  @override
  String get clearChat => 'Suhbatni tozalash';

  @override
  String get clearChatTitle => 'Suhbatni tozalaysizmi?';

  @override
  String get clearChatBody =>
      'Joriy suhbat xabarlari ilova xotirasidan o‘chadi.';

  @override
  String get cancel => 'Bekor qilish';

  @override
  String get clear => 'Tozalash';

  @override
  String get chatLocalNotice =>
      'Savol faqat shu ekranda ko‘rsatiladi. AI javoblari hozircha ulanmagan; savolingiz serverga yuborilmadi.';

  @override
  String get chatLocalStatus =>
      'AI integratsiyasi keyingi bosqichda qo‘shiladi';

  @override
  String get constitutionIntro =>
      'O‘zbekiston Respublikasi Konstitutsiyasining tuzilmasi';

  @override
  String get search => 'Qidirish';

  @override
  String get constitutionSearchHint => 'Modda raqami yoki kalit so‘z';

  @override
  String get sections => 'Bo‘limlar';

  @override
  String get sectionsCount => 'Bo‘lim';

  @override
  String get chaptersCount => 'Bob';

  @override
  String get articlesCount => 'Modda';

  @override
  String sectionLabel(Object number) {
    return '$number-bo‘lim';
  }

  @override
  String get sectionTitleUnavailable => 'Bo‘lim nomi va boblar hali ulanmagan';

  @override
  String get constitutionDataUnavailable =>
      'Konstitutsiya matni hali ilovaga kiritilmagan. Bu ekranda rasmiy matn ko‘rsatilmaydi.';

  @override
  String get searchInitial =>
      'Qidiruv uchun modda raqami yoki kalit so‘zni kiriting.';

  @override
  String get searchUnavailable =>
      'Qidiruv indeksi keyingi bosqichda qo‘shiladi. Hozircha rasmiy natijalar mavjud emas.';

  @override
  String articleTitle(Object number) {
    return '$number-modda';
  }

  @override
  String get articleDataUnavailable =>
      'Ushbu moddaning rasmiy matni ilovaga ulanmagan. Huquqiy matn uydirib ko‘rsatilmaydi.';

  @override
  String get bookmark => 'Saqlash';

  @override
  String get fontSmaller => 'Shriftni kichraytirish';

  @override
  String get fontLarger => 'Shriftni kattalashtirish';

  @override
  String get explainWithAi => 'AI ga tushuntirib ber';

  @override
  String get featureUnavailable => 'Bu imkoniyat keyingi bosqichda ulanadi.';

  @override
  String get savedTitle => 'Saqlanganlar';

  @override
  String get savedArticles => 'Moddalar';

  @override
  String get savedAnswers => 'AI javoblari';

  @override
  String get history => 'Suhbatlar';

  @override
  String get savedEmptyTitle => 'Hozircha bu yer bo‘sh';

  @override
  String get savedArticlesEmpty =>
      'Hozircha Konstitutsiyadan moddalar saqlanmagan.';

  @override
  String get savedAnswersEmpty =>
      'AI javoblari hali yaratilmaydi, shuning uchun saqlangan javoblar yo‘q.';

  @override
  String get historyEmpty =>
      'Suhbat tarixi qurilmaga saqlash bilan keyingi bosqichda qo‘shiladi.';

  @override
  String get temporaryState =>
      'Tanlovlar faqat ilova ochiq turgan paytda saqlanadi.';

  @override
  String get settingsTitle => 'Sozlamalar';

  @override
  String get appearance => 'Ko‘rinish';

  @override
  String get chooseTheme => 'Mavzu tanlang';

  @override
  String get interfaceLanguage => 'Interfeys tili';

  @override
  String get about => 'Ilova haqida';

  @override
  String get aboutDescription =>
      'Konstitutsiyani o‘rganishga yordam beruvchi mustaqil axborot loyihasi.';

  @override
  String get version => 'Versiya';

  @override
  String get privacy => 'Maxfiylik siyosati';

  @override
  String get privacyBody =>
      'Hozirgi ko‘rinishda ilova akkaunt talab qilmaydi. Chat savollari serverga yuborilmaydi va suhbat tarixi qurilmaga saqlanmaydi. Keyingi bosqichlarda ma’lumotlardan foydalanish tartibi ochiq ko‘rsatiladi.';

  @override
  String get disclaimer => 'Huquqiy izoh';

  @override
  String get disclaimerBody =>
      'UzLex AI O‘zbekiston Respublikasi davlat organi yoki rasmiy davlat axborot tizimi emas. Ilova mustaqil axborot loyihasidir. Kelajakda taqdim etiladigan AI javoblari umumiy axborot uchun bo‘lib, rasmiy yuridik maslahat o‘rnini bosmaydi.';

  @override
  String get officialSource => 'Rasmiy Konstitutsiya manbasi';

  @override
  String get sourceName => 'Lex.uz — manba havolasi keyingi bosqichda ulanadi';

  @override
  String get developer => 'Dasturchi bilan aloqa';

  @override
  String get developerPlaceholder => 'Aloqa ma’lumoti hozircha kiritilmagan';

  @override
  String get close => 'Yopish';

  @override
  String get articleSection => 'Konstitutsiya bo‘limi';

  @override
  String get articleChapter => 'Bob ma’lumoti mavjud emas';

  @override
  String get sourceReferences => 'Manbalar';

  @override
  String get copy => 'Nusxalash';

  @override
  String get share => 'Ulashish';

  @override
  String get notImplemented => 'Keyingi bosqichda';

  @override
  String get articleNumberError => 'Modda raqamini 1–155 oralig‘ida kiriting.';

  @override
  String get chapters => 'Boblar';

  @override
  String get preamble => 'Muqaddima';

  @override
  String get retry => 'Qayta urinish';

  @override
  String get noSearchResults => 'Mos moddalar topilmadi';

  @override
  String get searchPrompt => 'Modda raqami yoki kalit so‘zni kiriting.';

  @override
  String get bookmarked => 'Saqlangan';

  @override
  String get removeBookmark => 'Saqlangan moddadan olib tashlash';

  @override
  String get previousArticle => 'Oldingi modda';

  @override
  String get nextArticle => 'Keyingi modda';

  @override
  String get sectionArticles => 'Ushbu bo‘lim moddalari';

  @override
  String get articleUnavailable => 'Modda topilmadi.';

  @override
  String get readerError => 'Konstitutsiyani yuklab bo‘lmadi.';

  @override
  String articleCountLabel(Object count) {
    return '$count ta modda';
  }

  @override
  String chapterCountLabel(Object count) {
    return '$count ta bob';
  }

  @override
  String get savedPersistently => 'Saqlangan moddalar ushbu qurilmada qoladi.';

  @override
  String get assistantLoading => 'Javob tayyorlanmoqda…';

  @override
  String get assistantErrorTitle => 'Javob olishda xatolik';

  @override
  String get errorNetwork =>
      'Internetga ulanishni tekshiring va qayta urinib ko‘ring.';

  @override
  String get errorServerUnavailable =>
      'Serverga ulanib bo‘lmadi. Keyinroq qayta urinib ko‘ring.';

  @override
  String get errorTimeout => 'So‘rov vaqti tugadi. Qayta urinib ko‘ring.';

  @override
  String get errorValidation =>
      'Savol noto‘g‘ri yoki juda uzun. Matnni tekshiring.';

  @override
  String get errorRateLimit =>
      'So‘rovlar limiti oshib ketdi. Birozdan so‘ng qayta urinib ko‘ring.';

  @override
  String get errorUpstream =>
      'AI xizmati vaqtincha ishlamayapti. Keyinroq urinib ko‘ring.';

  @override
  String get errorNotConfigured => 'AI xizmati hozircha sozlanmagan.';

  @override
  String get errorUpstreamTimeout => 'AI serveridan javob kutish vaqti tugadi.';

  @override
  String get errorInvalidResponse => 'Serverdan noto‘g‘ri javob keldi.';

  @override
  String get errorUnknown =>
      'Kutilmagan xatolik yuz berdi. Qayta urinib ko‘ring.';

  @override
  String get openArticle => 'Moddani ochish';

  @override
  String get copiedMessage => 'Javob nusxalandi';

  @override
  String get chatAiNotice =>
      'Javoblar Konstitutsiya moddalariga asoslanadi va rasmiy yuridik maslahat emas.';

  @override
  String get saveAnswer => 'Javobni saqlash';

  @override
  String get answerSaved => 'Javob saqlandi';

  @override
  String get answerAlreadySaved => 'Bu javob allaqachon saqlangan';

  @override
  String get deleteSavedAnswer => 'Saqlangan javobni o‘chirish';

  @override
  String get newChat => 'Yangi suhbat';

  @override
  String get deleteConversation => 'Suhbatni o‘chirish';

  @override
  String get deleteConversationTitle => 'Suhbat o‘chirilsinmi?';

  @override
  String get deleteConversationBody =>
      'Ushbu suhbat va uning barcha xabarlari qurilmadan o‘chiriladi.';

  @override
  String messageCountLabel(Object count) {
    return '$count ta xabar';
  }

  @override
  String get questionLabel => 'Savol';

  @override
  String get settingsSavedNotice => 'Sozlamalar qurilmada doimiy saqlanadi.';

  @override
  String get questionTooLong => 'Savol juda uzun (maksimal 2000 belgi).';
}
