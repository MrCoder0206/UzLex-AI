// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appName => 'UzLex AI';

  @override
  String get tagline => 'Умный способ понять Конституцию';

  @override
  String get assistant => 'Помощник';

  @override
  String get constitution => 'Конституция';

  @override
  String get saved => 'Сохранённое';

  @override
  String get settings => 'Настройки';

  @override
  String get theme => 'Тема';

  @override
  String get themeSystem => 'Как в системе';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get language => 'Язык';

  @override
  String get languageUz => 'O‘zbekcha';

  @override
  String get languageRu => 'Русский';

  @override
  String get languageEn => 'English';

  @override
  String get greeting => 'Здравствуйте! Я помощник UzLex AI.';

  @override
  String get assistantIntro =>
      'Я готов помочь с вопросами о Конституции Республики Узбекистан.';

  @override
  String get assistantBadge => 'Помощник по правовой информации';

  @override
  String get promptsTitle => 'С чего начнём?';

  @override
  String get promptRights => 'Какие у меня основные права?';

  @override
  String get promptEducation =>
      'В какой статье закреплено право на образование?';

  @override
  String get promptDuties => 'Расскажи об обязанностях граждан.';

  @override
  String get promptWork => 'Как Конституция гарантирует право на труд?';

  @override
  String get chatHint => 'Введите вопрос…';

  @override
  String get send => 'Отправить';

  @override
  String get voice => 'Голосовой ввод';

  @override
  String get voiceUnavailable =>
      'Голосовой ввод будет добавлен на следующем этапе.';

  @override
  String get clearChat => 'Очистить беседу';

  @override
  String get clearChatTitle => 'Очистить беседу?';

  @override
  String get clearChatBody =>
      'Текущие сообщения будут удалены из памяти приложения.';

  @override
  String get cancel => 'Отмена';

  @override
  String get clear => 'Очистить';

  @override
  String get chatLocalNotice =>
      'Вопрос отображается только на этом экране. Ответы ИИ пока не подключены; вопрос не отправлен на сервер.';

  @override
  String get chatLocalStatus => 'Интеграция ИИ появится на следующем этапе';

  @override
  String get constitutionIntro => 'Структура Конституции Республики Узбекистан';

  @override
  String get search => 'Поиск';

  @override
  String get constitutionSearchHint => 'Номер статьи или ключевое слово';

  @override
  String get sections => 'Разделы';

  @override
  String get sectionsCount => 'Раздел';

  @override
  String get chaptersCount => 'Глава';

  @override
  String get articlesCount => 'Статья';

  @override
  String sectionLabel(Object number) {
    return 'Раздел $number';
  }

  @override
  String get sectionTitleUnavailable =>
      'Название раздела и главы ещё не подключены';

  @override
  String get constitutionDataUnavailable =>
      'Текст Конституции ещё не добавлен в приложение. Официальный текст здесь не отображается.';

  @override
  String get searchInitial => 'Введите номер статьи или ключевое слово.';

  @override
  String get searchUnavailable =>
      'Поисковый индекс будет добавлен на следующем этапе. Официальных результатов пока нет.';

  @override
  String articleTitle(Object number) {
    return 'Статья $number';
  }

  @override
  String get articleDataUnavailable =>
      'Официальный текст этой статьи не подключён. Текст нормы не будет выдуман.';

  @override
  String get bookmark => 'Сохранить';

  @override
  String get fontSmaller => 'Уменьшить шрифт';

  @override
  String get fontLarger => 'Увеличить шрифт';

  @override
  String get explainWithAi => 'Попросить ИИ объяснить';

  @override
  String get featureUnavailable =>
      'Функция будет подключена на следующем этапе.';

  @override
  String get savedTitle => 'Сохранённое';

  @override
  String get savedArticles => 'Статьи';

  @override
  String get savedAnswers => 'Ответы ИИ';

  @override
  String get history => 'Беседы';

  @override
  String get savedEmptyTitle => 'Пока здесь пусто';

  @override
  String get savedArticlesEmpty => 'Пока нет сохранённых статей Конституции.';

  @override
  String get savedAnswersEmpty =>
      'Ответы ИИ пока не создаются, поэтому сохранённых ответов нет.';

  @override
  String get historyEmpty =>
      'История бесед и её сохранение на устройстве появятся на следующем этапе.';

  @override
  String get temporaryState =>
      'Выборы хранятся только пока приложение открыто.';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get appearance => 'Внешний вид';

  @override
  String get chooseTheme => 'Выберите тему';

  @override
  String get interfaceLanguage => 'Язык интерфейса';

  @override
  String get about => 'О приложении';

  @override
  String get aboutDescription =>
      'Независимый информационный проект для изучения Конституции.';

  @override
  String get version => 'Версия';

  @override
  String get privacy => 'Политика конфиденциальности';

  @override
  String get privacyBody =>
      'В текущей версии регистрация не требуется. Вопросы чата не отправляются на сервер, история бесед не сохраняется на устройстве. Порядок обработки данных будущих функций будет указан отдельно.';

  @override
  String get disclaimer => 'Правовая информация';

  @override
  String get disclaimerBody =>
      'UzLex AI не является государственным органом или официальной информационной системой Республики Узбекистан. Это независимый информационный проект. Будущие ответы ИИ будут носить общий информационный характер и не заменят официальную юридическую консультацию.';

  @override
  String get officialSource => 'Официальный источник Конституции';

  @override
  String get sourceName => 'Lex.uz — ссылка на источник появится позже';

  @override
  String get developer => 'Связь с разработчиком';

  @override
  String get developerPlaceholder => 'Контактные данные пока не указаны';

  @override
  String get close => 'Закрыть';

  @override
  String get articleSection => 'Раздел Конституции';

  @override
  String get articleChapter => 'Сведения о главе отсутствуют';

  @override
  String get sourceReferences => 'Источники';

  @override
  String get copy => 'Копировать';

  @override
  String get share => 'Поделиться';

  @override
  String get notImplemented => 'На следующем этапе';

  @override
  String get articleNumberError => 'Введите номер статьи от 1 до 155.';

  @override
  String get chapters => 'Главы';

  @override
  String get preamble => 'Преамбула';

  @override
  String get retry => 'Повторить';

  @override
  String get noSearchResults => 'Подходящие статьи не найдены';

  @override
  String get searchPrompt => 'Введите номер статьи или ключевое слово.';

  @override
  String get bookmarked => 'Сохранено';

  @override
  String get removeBookmark => 'Удалить статью из сохранённых';

  @override
  String get previousArticle => 'Предыдущая статья';

  @override
  String get nextArticle => 'Следующая статья';

  @override
  String get sectionArticles => 'Статьи этого раздела';

  @override
  String get articleUnavailable => 'Статья не найдена.';

  @override
  String get readerError => 'Не удалось загрузить Конституцию.';

  @override
  String articleCountLabel(Object count) {
    return 'Статей: $count';
  }

  @override
  String chapterCountLabel(Object count) {
    return 'Глав: $count';
  }

  @override
  String get savedPersistently => 'Сохранённые статьи остаются на устройстве.';

  @override
  String get assistantLoading => 'Подготовка ответа…';

  @override
  String get assistantErrorTitle => 'Ошибка при получении ответа';

  @override
  String get errorNetwork =>
      'Проверьте подключение к интернету и повторите попытку.';

  @override
  String get errorServerUnavailable =>
      'Не удалось подключиться к серверу. Попробуйте позже.';

  @override
  String get errorTimeout =>
      'Время ожидания запроса истекло. Повторите попытку.';

  @override
  String get errorValidation =>
      'Вопрос некорректный или слишком длинный. Проверьте текст.';

  @override
  String get errorRateLimit =>
      'Превышен лимит запросов. Повторите попытку позже.';

  @override
  String get errorUpstream =>
      'Сервис ИИ временно недоступен. Попробуйте позже.';

  @override
  String get errorNotConfigured => 'Сервис ИИ пока не настроен.';

  @override
  String get errorUpstreamTimeout =>
      'Превышено время ожидания ответа от сервера ИИ.';

  @override
  String get errorInvalidResponse => 'Получен некорректный ответ от сервера.';

  @override
  String get errorUnknown =>
      'Произошла непредвиденная ошибка. Повторите попытку.';

  @override
  String get openArticle => 'Открыть статью';

  @override
  String get copiedMessage => 'Ответ скопирован';

  @override
  String get chatAiNotice =>
      'Ответы основаны на статьях Конституции и не являются официальной юридической консультацией.';

  @override
  String get saveAnswer => 'Сохранить ответ';

  @override
  String get answerSaved => 'Ответ сохранён';

  @override
  String get answerAlreadySaved => 'Этот ответ уже сохранён';

  @override
  String get deleteSavedAnswer => 'Удалить сохранённый ответ';

  @override
  String get newChat => 'Новый чат';

  @override
  String get deleteConversation => 'Удалить беседу';

  @override
  String get deleteConversationTitle => 'Удалить беседу?';

  @override
  String get deleteConversationBody =>
      'Эта беседа и все её сообщения будут удалены с устройства.';

  @override
  String messageCountLabel(Object count) {
    return '$count сообщ.';
  }

  @override
  String get questionLabel => 'Вопрос';

  @override
  String get settingsSavedNotice => 'Настройки сохраняются на устройстве.';

  @override
  String get questionTooLong =>
      'Вопрос слишком длинный (максимум 2000 символов).';
}
