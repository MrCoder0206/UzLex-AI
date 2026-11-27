import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_uz.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
    Locale('uz'),
  ];

  /// No description provided for @appName.
  ///
  /// In uz, this message translates to:
  /// **'UzLex AI'**
  String get appName;

  /// No description provided for @tagline.
  ///
  /// In uz, this message translates to:
  /// **'Konstitutsiyani anglashning aqlli yo‘li'**
  String get tagline;

  /// No description provided for @assistant.
  ///
  /// In uz, this message translates to:
  /// **'Yordamchi'**
  String get assistant;

  /// No description provided for @constitution.
  ///
  /// In uz, this message translates to:
  /// **'Konstitutsiya'**
  String get constitution;

  /// No description provided for @saved.
  ///
  /// In uz, this message translates to:
  /// **'Saqlanganlar'**
  String get saved;

  /// No description provided for @settings.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalar'**
  String get settings;

  /// No description provided for @theme.
  ///
  /// In uz, this message translates to:
  /// **'Mavzu'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In uz, this message translates to:
  /// **'Tizim sozlamasi'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In uz, this message translates to:
  /// **'Yorug‘'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In uz, this message translates to:
  /// **'Qorong‘i'**
  String get themeDark;

  /// No description provided for @language.
  ///
  /// In uz, this message translates to:
  /// **'Til'**
  String get language;

  /// No description provided for @languageUz.
  ///
  /// In uz, this message translates to:
  /// **'O‘zbekcha'**
  String get languageUz;

  /// No description provided for @languageRu.
  ///
  /// In uz, this message translates to:
  /// **'Русский'**
  String get languageRu;

  /// No description provided for @languageEn.
  ///
  /// In uz, this message translates to:
  /// **'English'**
  String get languageEn;

  /// No description provided for @greeting.
  ///
  /// In uz, this message translates to:
  /// **'Assalomu alaykum! Men UzLex AI yordamchisiman.'**
  String get greeting;

  /// No description provided for @assistantIntro.
  ///
  /// In uz, this message translates to:
  /// **'O‘zbekiston Respublikasi Konstitutsiyasi bo‘yicha savollaringizga javob berishga tayyorman.'**
  String get assistantIntro;

  /// No description provided for @assistantBadge.
  ///
  /// In uz, this message translates to:
  /// **'Huquqiy bilim yordamchisi'**
  String get assistantBadge;

  /// No description provided for @promptsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Nimadan boshlaymiz?'**
  String get promptsTitle;

  /// No description provided for @promptRights.
  ///
  /// In uz, this message translates to:
  /// **'Mening asosiy huquqlarim nimalardan iborat?'**
  String get promptRights;

  /// No description provided for @promptEducation.
  ///
  /// In uz, this message translates to:
  /// **'Ta’lim olish huquqi qaysi moddada belgilangan?'**
  String get promptEducation;

  /// No description provided for @promptDuties.
  ///
  /// In uz, this message translates to:
  /// **'Fuqarolarning majburiyatlari haqida tushuntir.'**
  String get promptDuties;

  /// No description provided for @promptWork.
  ///
  /// In uz, this message translates to:
  /// **'Konstitutsiyada mehnat huquqi qanday kafolatlangan?'**
  String get promptWork;

  /// No description provided for @chatHint.
  ///
  /// In uz, this message translates to:
  /// **'Savolingizni yozing…'**
  String get chatHint;

  /// No description provided for @send.
  ///
  /// In uz, this message translates to:
  /// **'Yuborish'**
  String get send;

  /// No description provided for @voice.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli kiritish'**
  String get voice;

  /// No description provided for @voiceUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli kiritish keyingi bosqichda ulanadi.'**
  String get voiceUnavailable;

  /// No description provided for @clearChat.
  ///
  /// In uz, this message translates to:
  /// **'Suhbatni tozalash'**
  String get clearChat;

  /// No description provided for @clearChatTitle.
  ///
  /// In uz, this message translates to:
  /// **'Suhbatni tozalaysizmi?'**
  String get clearChatTitle;

  /// No description provided for @clearChatBody.
  ///
  /// In uz, this message translates to:
  /// **'Joriy suhbat xabarlari ilova xotirasidan o‘chadi.'**
  String get clearChatBody;

  /// No description provided for @cancel.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish'**
  String get cancel;

  /// No description provided for @clear.
  ///
  /// In uz, this message translates to:
  /// **'Tozalash'**
  String get clear;

  /// No description provided for @chatLocalNotice.
  ///
  /// In uz, this message translates to:
  /// **'Savol faqat shu ekranda ko‘rsatiladi. AI javoblari hozircha ulanmagan; savolingiz serverga yuborilmadi.'**
  String get chatLocalNotice;

  /// No description provided for @chatLocalStatus.
  ///
  /// In uz, this message translates to:
  /// **'AI integratsiyasi keyingi bosqichda qo‘shiladi'**
  String get chatLocalStatus;

  /// No description provided for @constitutionIntro.
  ///
  /// In uz, this message translates to:
  /// **'O‘zbekiston Respublikasi Konstitutsiyasining tuzilmasi'**
  String get constitutionIntro;

  /// No description provided for @search.
  ///
  /// In uz, this message translates to:
  /// **'Qidirish'**
  String get search;

  /// No description provided for @constitutionSearchHint.
  ///
  /// In uz, this message translates to:
  /// **'Modda raqami yoki kalit so‘z'**
  String get constitutionSearchHint;

  /// No description provided for @sections.
  ///
  /// In uz, this message translates to:
  /// **'Bo‘limlar'**
  String get sections;

  /// No description provided for @sectionsCount.
  ///
  /// In uz, this message translates to:
  /// **'Bo‘lim'**
  String get sectionsCount;

  /// No description provided for @chaptersCount.
  ///
  /// In uz, this message translates to:
  /// **'Bob'**
  String get chaptersCount;

  /// No description provided for @articlesCount.
  ///
  /// In uz, this message translates to:
  /// **'Modda'**
  String get articlesCount;

  /// No description provided for @sectionLabel.
  ///
  /// In uz, this message translates to:
  /// **'{number}-bo‘lim'**
  String sectionLabel(Object number);

  /// No description provided for @sectionTitleUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Bo‘lim nomi va boblar hali ulanmagan'**
  String get sectionTitleUnavailable;

  /// No description provided for @constitutionDataUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Konstitutsiya matni hali ilovaga kiritilmagan. Bu ekranda rasmiy matn ko‘rsatilmaydi.'**
  String get constitutionDataUnavailable;

  /// No description provided for @searchInitial.
  ///
  /// In uz, this message translates to:
  /// **'Qidiruv uchun modda raqami yoki kalit so‘zni kiriting.'**
  String get searchInitial;

  /// No description provided for @searchUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Qidiruv indeksi keyingi bosqichda qo‘shiladi. Hozircha rasmiy natijalar mavjud emas.'**
  String get searchUnavailable;

  /// No description provided for @articleTitle.
  ///
  /// In uz, this message translates to:
  /// **'{number}-modda'**
  String articleTitle(Object number);

  /// No description provided for @articleDataUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Ushbu moddaning rasmiy matni ilovaga ulanmagan. Huquqiy matn uydirib ko‘rsatilmaydi.'**
  String get articleDataUnavailable;

  /// No description provided for @bookmark.
  ///
  /// In uz, this message translates to:
  /// **'Saqlash'**
  String get bookmark;

  /// No description provided for @fontSmaller.
  ///
  /// In uz, this message translates to:
  /// **'Shriftni kichraytirish'**
  String get fontSmaller;

  /// No description provided for @fontLarger.
  ///
  /// In uz, this message translates to:
  /// **'Shriftni kattalashtirish'**
  String get fontLarger;

  /// No description provided for @explainWithAi.
  ///
  /// In uz, this message translates to:
  /// **'AI ga tushuntirib ber'**
  String get explainWithAi;

  /// No description provided for @featureUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Bu imkoniyat keyingi bosqichda ulanadi.'**
  String get featureUnavailable;

  /// No description provided for @savedTitle.
  ///
  /// In uz, this message translates to:
  /// **'Saqlanganlar'**
  String get savedTitle;

  /// No description provided for @savedArticles.
  ///
  /// In uz, this message translates to:
  /// **'Moddalar'**
  String get savedArticles;

  /// No description provided for @savedAnswers.
  ///
  /// In uz, this message translates to:
  /// **'AI javoblari'**
  String get savedAnswers;

  /// No description provided for @history.
  ///
  /// In uz, this message translates to:
  /// **'Suhbatlar'**
  String get history;

  /// No description provided for @savedEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha bu yer bo‘sh'**
  String get savedEmptyTitle;

  /// No description provided for @savedArticlesEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hozircha Konstitutsiyadan moddalar saqlanmagan.'**
  String get savedArticlesEmpty;

  /// No description provided for @savedAnswersEmpty.
  ///
  /// In uz, this message translates to:
  /// **'AI javoblari hali yaratilmaydi, shuning uchun saqlangan javoblar yo‘q.'**
  String get savedAnswersEmpty;

  /// No description provided for @historyEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Suhbat tarixi qurilmaga saqlash bilan keyingi bosqichda qo‘shiladi.'**
  String get historyEmpty;

  /// No description provided for @temporaryState.
  ///
  /// In uz, this message translates to:
  /// **'Tanlovlar faqat ilova ochiq turgan paytda saqlanadi.'**
  String get temporaryState;

  /// No description provided for @settingsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalar'**
  String get settingsTitle;

  /// No description provided for @appearance.
  ///
  /// In uz, this message translates to:
  /// **'Ko‘rinish'**
  String get appearance;

  /// No description provided for @chooseTheme.
  ///
  /// In uz, this message translates to:
  /// **'Mavzu tanlang'**
  String get chooseTheme;

  /// No description provided for @interfaceLanguage.
  ///
  /// In uz, this message translates to:
  /// **'Interfeys tili'**
  String get interfaceLanguage;

  /// No description provided for @about.
  ///
  /// In uz, this message translates to:
  /// **'Ilova haqida'**
  String get about;

  /// No description provided for @aboutDescription.
  ///
  /// In uz, this message translates to:
  /// **'Konstitutsiyani o‘rganishga yordam beruvchi mustaqil axborot loyihasi.'**
  String get aboutDescription;

  /// No description provided for @version.
  ///
  /// In uz, this message translates to:
  /// **'Versiya'**
  String get version;

  /// No description provided for @privacy.
  ///
  /// In uz, this message translates to:
  /// **'Maxfiylik siyosati'**
  String get privacy;

  /// No description provided for @privacyBody.
  ///
  /// In uz, this message translates to:
  /// **'Hozirgi ko‘rinishda ilova akkaunt talab qilmaydi. Chat savollari serverga yuborilmaydi va suhbat tarixi qurilmaga saqlanmaydi. Keyingi bosqichlarda ma’lumotlardan foydalanish tartibi ochiq ko‘rsatiladi.'**
  String get privacyBody;

  /// No description provided for @disclaimer.
  ///
  /// In uz, this message translates to:
  /// **'Huquqiy izoh'**
  String get disclaimer;

  /// No description provided for @disclaimerBody.
  ///
  /// In uz, this message translates to:
  /// **'UzLex AI O‘zbekiston Respublikasi davlat organi yoki rasmiy davlat axborot tizimi emas. Ilova mustaqil axborot loyihasidir. Kelajakda taqdim etiladigan AI javoblari umumiy axborot uchun bo‘lib, rasmiy yuridik maslahat o‘rnini bosmaydi.'**
  String get disclaimerBody;

  /// No description provided for @officialSource.
  ///
  /// In uz, this message translates to:
  /// **'Rasmiy Konstitutsiya manbasi'**
  String get officialSource;

  /// No description provided for @sourceName.
  ///
  /// In uz, this message translates to:
  /// **'Lex.uz — manba havolasi keyingi bosqichda ulanadi'**
  String get sourceName;

  /// No description provided for @developer.
  ///
  /// In uz, this message translates to:
  /// **'Dasturchi bilan aloqa'**
  String get developer;

  /// No description provided for @developerPlaceholder.
  ///
  /// In uz, this message translates to:
  /// **'Aloqa ma’lumoti hozircha kiritilmagan'**
  String get developerPlaceholder;

  /// No description provided for @close.
  ///
  /// In uz, this message translates to:
  /// **'Yopish'**
  String get close;

  /// No description provided for @articleSection.
  ///
  /// In uz, this message translates to:
  /// **'Konstitutsiya bo‘limi'**
  String get articleSection;

  /// No description provided for @articleChapter.
  ///
  /// In uz, this message translates to:
  /// **'Bob ma’lumoti mavjud emas'**
  String get articleChapter;

  /// No description provided for @sourceReferences.
  ///
  /// In uz, this message translates to:
  /// **'Manbalar'**
  String get sourceReferences;

  /// No description provided for @copy.
  ///
  /// In uz, this message translates to:
  /// **'Nusxalash'**
  String get copy;

  /// No description provided for @share.
  ///
  /// In uz, this message translates to:
  /// **'Ulashish'**
  String get share;

  /// No description provided for @notImplemented.
  ///
  /// In uz, this message translates to:
  /// **'Keyingi bosqichda'**
  String get notImplemented;

  /// No description provided for @articleNumberError.
  ///
  /// In uz, this message translates to:
  /// **'Modda raqamini 1–155 oralig‘ida kiriting.'**
  String get articleNumberError;

  /// No description provided for @chapters.
  ///
  /// In uz, this message translates to:
  /// **'Boblar'**
  String get chapters;

  /// No description provided for @preamble.
  ///
  /// In uz, this message translates to:
  /// **'Muqaddima'**
  String get preamble;

  /// No description provided for @retry.
  ///
  /// In uz, this message translates to:
  /// **'Qayta urinish'**
  String get retry;

  /// No description provided for @noSearchResults.
  ///
  /// In uz, this message translates to:
  /// **'Mos moddalar topilmadi'**
  String get noSearchResults;

  /// No description provided for @searchPrompt.
  ///
  /// In uz, this message translates to:
  /// **'Modda raqami yoki kalit so‘zni kiriting.'**
  String get searchPrompt;

  /// No description provided for @bookmarked.
  ///
  /// In uz, this message translates to:
  /// **'Saqlangan'**
  String get bookmarked;

  /// No description provided for @removeBookmark.
  ///
  /// In uz, this message translates to:
  /// **'Saqlangan moddadan olib tashlash'**
  String get removeBookmark;

  /// No description provided for @previousArticle.
  ///
  /// In uz, this message translates to:
  /// **'Oldingi modda'**
  String get previousArticle;

  /// No description provided for @nextArticle.
  ///
  /// In uz, this message translates to:
  /// **'Keyingi modda'**
  String get nextArticle;

  /// No description provided for @sectionArticles.
  ///
  /// In uz, this message translates to:
  /// **'Ushbu bo‘lim moddalari'**
  String get sectionArticles;

  /// No description provided for @articleUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Modda topilmadi.'**
  String get articleUnavailable;

  /// No description provided for @readerError.
  ///
  /// In uz, this message translates to:
  /// **'Konstitutsiyani yuklab bo‘lmadi.'**
  String get readerError;

  /// No description provided for @articleCountLabel.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta modda'**
  String articleCountLabel(Object count);

  /// No description provided for @chapterCountLabel.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta bob'**
  String chapterCountLabel(Object count);

  /// No description provided for @savedPersistently.
  ///
  /// In uz, this message translates to:
  /// **'Saqlangan moddalar ushbu qurilmada qoladi.'**
  String get savedPersistently;

  /// No description provided for @assistantLoading.
  ///
  /// In uz, this message translates to:
  /// **'Javob tayyorlanmoqda…'**
  String get assistantLoading;

  /// No description provided for @assistantErrorTitle.
  ///
  /// In uz, this message translates to:
  /// **'Javob olishda xatolik'**
  String get assistantErrorTitle;

  /// No description provided for @errorNetwork.
  ///
  /// In uz, this message translates to:
  /// **'Internetga ulanishni tekshiring va qayta urinib ko‘ring.'**
  String get errorNetwork;

  /// No description provided for @errorServerUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Serverga ulanib bo‘lmadi. Keyinroq qayta urinib ko‘ring.'**
  String get errorServerUnavailable;

  /// No description provided for @errorTimeout.
  ///
  /// In uz, this message translates to:
  /// **'So‘rov vaqti tugadi. Qayta urinib ko‘ring.'**
  String get errorTimeout;

  /// No description provided for @errorValidation.
  ///
  /// In uz, this message translates to:
  /// **'Savol noto‘g‘ri yoki juda uzun. Matnni tekshiring.'**
  String get errorValidation;

  /// No description provided for @errorRateLimit.
  ///
  /// In uz, this message translates to:
  /// **'So‘rovlar limiti oshib ketdi. Birozdan so‘ng qayta urinib ko‘ring.'**
  String get errorRateLimit;

  /// No description provided for @errorUpstream.
  ///
  /// In uz, this message translates to:
  /// **'AI xizmati vaqtincha ishlamayapti. Keyinroq urinib ko‘ring.'**
  String get errorUpstream;

  /// No description provided for @errorNotConfigured.
  ///
  /// In uz, this message translates to:
  /// **'AI xizmati hozircha sozlanmagan.'**
  String get errorNotConfigured;

  /// No description provided for @errorUpstreamTimeout.
  ///
  /// In uz, this message translates to:
  /// **'AI serveridan javob kutish vaqti tugadi.'**
  String get errorUpstreamTimeout;

  /// No description provided for @errorInvalidResponse.
  ///
  /// In uz, this message translates to:
  /// **'Serverdan noto‘g‘ri javob keldi.'**
  String get errorInvalidResponse;

  /// No description provided for @errorUnknown.
  ///
  /// In uz, this message translates to:
  /// **'Kutilmagan xatolik yuz berdi. Qayta urinib ko‘ring.'**
  String get errorUnknown;

  /// No description provided for @openArticle.
  ///
  /// In uz, this message translates to:
  /// **'Moddani ochish'**
  String get openArticle;

  /// No description provided for @copiedMessage.
  ///
  /// In uz, this message translates to:
  /// **'Javob nusxalandi'**
  String get copiedMessage;

  /// No description provided for @chatAiNotice.
  ///
  /// In uz, this message translates to:
  /// **'Javoblar Konstitutsiya moddalariga asoslanadi va rasmiy yuridik maslahat emas.'**
  String get chatAiNotice;

  /// No description provided for @saveAnswer.
  ///
  /// In uz, this message translates to:
  /// **'Javobni saqlash'**
  String get saveAnswer;

  /// No description provided for @answerSaved.
  ///
  /// In uz, this message translates to:
  /// **'Javob saqlandi'**
  String get answerSaved;

  /// No description provided for @answerAlreadySaved.
  ///
  /// In uz, this message translates to:
  /// **'Bu javob allaqachon saqlangan'**
  String get answerAlreadySaved;

  /// No description provided for @deleteSavedAnswer.
  ///
  /// In uz, this message translates to:
  /// **'Saqlangan javobni o‘chirish'**
  String get deleteSavedAnswer;

  /// No description provided for @newChat.
  ///
  /// In uz, this message translates to:
  /// **'Yangi suhbat'**
  String get newChat;

  /// No description provided for @deleteConversation.
  ///
  /// In uz, this message translates to:
  /// **'Suhbatni o‘chirish'**
  String get deleteConversation;

  /// No description provided for @deleteConversationTitle.
  ///
  /// In uz, this message translates to:
  /// **'Suhbat o‘chirilsinmi?'**
  String get deleteConversationTitle;

  /// No description provided for @deleteConversationBody.
  ///
  /// In uz, this message translates to:
  /// **'Ushbu suhbat va uning barcha xabarlari qurilmadan o‘chiriladi.'**
  String get deleteConversationBody;

  /// No description provided for @messageCountLabel.
  ///
  /// In uz, this message translates to:
  /// **'{count} ta xabar'**
  String messageCountLabel(Object count);

  /// No description provided for @questionLabel.
  ///
  /// In uz, this message translates to:
  /// **'Savol'**
  String get questionLabel;

  /// No description provided for @settingsSavedNotice.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalar qurilmada doimiy saqlanadi.'**
  String get settingsSavedNotice;

  /// No description provided for @questionTooLong.
  ///
  /// In uz, this message translates to:
  /// **'Savol juda uzun (maksimal 2000 belgi).'**
  String get questionTooLong;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru', 'uz'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
    case 'uz':
      return AppLocalizationsUz();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
