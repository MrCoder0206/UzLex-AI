// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'UzLex AI';

  @override
  String get tagline => 'A smarter way to understand the Constitution';

  @override
  String get assistant => 'Assistant';

  @override
  String get constitution => 'Constitution';

  @override
  String get saved => 'Saved';

  @override
  String get settings => 'Settings';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System default';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get language => 'Language';

  @override
  String get languageUz => 'O‘zbekcha';

  @override
  String get languageRu => 'Русский';

  @override
  String get languageEn => 'English';

  @override
  String get greeting => 'Hello! I’m the UzLex AI assistant.';

  @override
  String get assistantIntro =>
      'I’m here to help with questions about the Constitution of the Republic of Uzbekistan.';

  @override
  String get assistantBadge => 'Legal information assistant';

  @override
  String get promptsTitle => 'Where should we start?';

  @override
  String get promptRights => 'What are my fundamental rights?';

  @override
  String get promptEducation =>
      'Which article establishes the right to education?';

  @override
  String get promptDuties => 'Explain citizens’ responsibilities.';

  @override
  String get promptWork =>
      'How does the Constitution guarantee the right to work?';

  @override
  String get chatHint => 'Write your question…';

  @override
  String get send => 'Send';

  @override
  String get voice => 'Voice input';

  @override
  String get voiceUnavailable => 'Voice input will be added in a later phase.';

  @override
  String get clearChat => 'Clear conversation';

  @override
  String get clearChatTitle => 'Clear conversation?';

  @override
  String get clearChatBody =>
      'Current messages will be removed from app memory.';

  @override
  String get cancel => 'Cancel';

  @override
  String get clear => 'Clear';

  @override
  String get chatLocalNotice =>
      'Your question appears only on this screen. AI responses are not connected yet; your question was not sent to a server.';

  @override
  String get chatLocalStatus => 'AI integration will be added in a later phase';

  @override
  String get constitutionIntro =>
      'Structure of the Constitution of the Republic of Uzbekistan';

  @override
  String get search => 'Search';

  @override
  String get constitutionSearchHint => 'Article number or keyword';

  @override
  String get sections => 'Sections';

  @override
  String get sectionsCount => 'Sections';

  @override
  String get chaptersCount => 'Chapters';

  @override
  String get articlesCount => 'Articles';

  @override
  String sectionLabel(Object number) {
    return 'Section $number';
  }

  @override
  String get sectionTitleUnavailable =>
      'Section and chapter titles are not connected yet';

  @override
  String get constitutionDataUnavailable =>
      'The Constitution text has not been added to the app. Official legal text is not shown here.';

  @override
  String get searchInitial => 'Enter an article number or keyword.';

  @override
  String get searchUnavailable =>
      'The search index will be added in a later phase. No official results are available yet.';

  @override
  String articleTitle(Object number) {
    return 'Article $number';
  }

  @override
  String get articleDataUnavailable =>
      'The official text of this article is not connected. No legal text will be fabricated.';

  @override
  String get bookmark => 'Save';

  @override
  String get fontSmaller => 'Decrease font size';

  @override
  String get fontLarger => 'Increase font size';

  @override
  String get explainWithAi => 'Ask AI to explain';

  @override
  String get featureUnavailable =>
      'This feature will be connected in a later phase.';

  @override
  String get savedTitle => 'Saved';

  @override
  String get savedArticles => 'Articles';

  @override
  String get savedAnswers => 'AI answers';

  @override
  String get history => 'Conversations';

  @override
  String get savedEmptyTitle => 'Nothing here yet';

  @override
  String get savedArticlesEmpty =>
      'No Constitution articles have been saved yet.';

  @override
  String get savedAnswersEmpty =>
      'AI answers are not generated yet, so there are no saved answers.';

  @override
  String get historyEmpty =>
      'Conversation history and on-device storage will be added in a later phase.';

  @override
  String get temporaryState => 'Selections last only while the app is open.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get appearance => 'Appearance';

  @override
  String get chooseTheme => 'Choose a theme';

  @override
  String get interfaceLanguage => 'Interface language';

  @override
  String get about => 'About';

  @override
  String get aboutDescription =>
      'An independent information project to help people explore the Constitution.';

  @override
  String get version => 'Version';

  @override
  String get privacy => 'Privacy policy';

  @override
  String get privacyBody =>
      'The current app does not require an account. Chat questions are not sent to a server, and conversation history is not stored on the device. Data practices for future features will be explained separately.';

  @override
  String get disclaimer => 'Legal disclaimer';

  @override
  String get disclaimerBody =>
      'UzLex AI is not a government body or an official information system of the Republic of Uzbekistan. It is an independent information project. Future AI responses will provide general information and will not replace official legal advice.';

  @override
  String get officialSource => 'Official Constitution source';

  @override
  String get sourceName => 'Lex.uz — source link to be added later';

  @override
  String get developer => 'Developer contact';

  @override
  String get developerPlaceholder => 'Contact details have not been provided';

  @override
  String get close => 'Close';

  @override
  String get articleSection => 'Constitution section';

  @override
  String get articleChapter => 'Chapter information is unavailable';

  @override
  String get sourceReferences => 'Sources';

  @override
  String get copy => 'Copy';

  @override
  String get share => 'Share';

  @override
  String get notImplemented => 'Coming in a later phase';

  @override
  String get articleNumberError => 'Enter an article number from 1 to 155.';

  @override
  String get chapters => 'Chapters';

  @override
  String get preamble => 'Preamble';

  @override
  String get retry => 'Retry';

  @override
  String get noSearchResults => 'No matching articles';

  @override
  String get searchPrompt => 'Enter an article number or keyword.';

  @override
  String get bookmarked => 'Saved';

  @override
  String get removeBookmark => 'Remove saved article';

  @override
  String get previousArticle => 'Previous article';

  @override
  String get nextArticle => 'Next article';

  @override
  String get sectionArticles => 'Articles in this section';

  @override
  String get articleUnavailable => 'Article not found.';

  @override
  String get readerError => 'The Constitution could not be loaded.';

  @override
  String articleCountLabel(Object count) {
    return '$count articles';
  }

  @override
  String chapterCountLabel(Object count) {
    return '$count chapters';
  }

  @override
  String get savedPersistently => 'Saved articles remain on this device.';

  @override
  String get assistantLoading => 'Preparing answer…';

  @override
  String get assistantErrorTitle => 'Error getting answer';

  @override
  String get errorNetwork =>
      'Please check your internet connection and try again.';

  @override
  String get errorServerUnavailable =>
      'Unable to connect to the server. Please try again later.';

  @override
  String get errorTimeout => 'Request timed out. Please try again.';

  @override
  String get errorValidation =>
      'Invalid or too long question. Please check your text.';

  @override
  String get errorRateLimit => 'Rate limit exceeded. Please try again shortly.';

  @override
  String get errorUpstream =>
      'AI service is temporarily unavailable. Please try again later.';

  @override
  String get errorNotConfigured => 'AI service is not configured yet.';

  @override
  String get errorUpstreamTimeout =>
      'AI server timed out waiting for a response.';

  @override
  String get errorInvalidResponse =>
      'Received an invalid response from the server.';

  @override
  String get errorUnknown => 'An unexpected error occurred. Please try again.';

  @override
  String get openArticle => 'Open article';

  @override
  String get copiedMessage => 'Answer copied';

  @override
  String get chatAiNotice =>
      'Answers are based on Constitution articles and are not official legal advice.';

  @override
  String get saveAnswer => 'Save answer';

  @override
  String get answerSaved => 'Answer saved';

  @override
  String get answerAlreadySaved => 'This answer is already saved';

  @override
  String get deleteSavedAnswer => 'Delete saved answer';

  @override
  String get newChat => 'New chat';

  @override
  String get deleteConversation => 'Delete conversation';

  @override
  String get deleteConversationTitle => 'Delete conversation?';

  @override
  String get deleteConversationBody =>
      'This conversation and all its messages will be deleted from this device.';

  @override
  String messageCountLabel(Object count) {
    return '$count messages';
  }

  @override
  String get questionLabel => 'Question';

  @override
  String get settingsSavedNotice =>
      'Settings are saved persistently on this device.';

  @override
  String get questionTooLong =>
      'Question is too long (maximum 2000 characters).';
}
