/// Every text in the console. Pass your own to `Netra(strings: ...)` to
/// translate it; what you leave out stays English.
class NetraStrings {
  const NetraStrings({
    this.title = 'Console',
    this.search = 'Search',
    this.clearSearch = 'Clear search',
    this.tools = 'Tools',
    this.customTool = 'Custom',
    this.liveValues = 'Live values',
    this.refresh = 'Refresh',
    this.readAt = _readAt,
    this.viewAsText = 'View as text',
    this.viewAsTree = 'View as tree',
    this.more = 'More',
    this.export = 'Export all',
    this.clear = 'Clear all',
    this.cleared = 'Entries cleared',
    this.undo = 'Undo',
    this.lock = 'Lock console',
    this.showButton = 'Show floating button',
    this.hideButton = 'Hide floating button',
    this.openConsole = 'Open console',
    this.closePanel = 'Close panel',
    this.newProblems = _newProblems,
    this.all = 'All',
    this.problems = 'Problems',
    this.network = 'Network',
    this.logs = 'Logs',
    this.storage = 'Storage',
    this.navigation = 'Navigation',
    this.newEntries = _newEntries,
    this.emptyTitle = 'Nothing logged yet',
    this.emptyBody = 'Use the app, then come back. New entries appear here.',
    this.noProblemsTitle = 'No problems',
    this.noProblemsBody = 'Failed requests, warnings and errors appear here.',
    this.noNetworkTitle = 'No requests yet',
    this.noNetworkBody =
        'Add NetraDioInterceptor to Dio, or call network(), to see them here.',
    this.noLogsTitle = 'No messages yet',
    this.noLogsBody = 'Messages from log() appear here.',
    this.noStorageTitle = 'No storage access yet',
    this.noStorageBody = 'Calls to database() appear here.',
    this.noNavigationTitle = 'No page changes yet',
    this.noNavigationBody =
        'Add NetraNavigatorObserver to your app to see them here.',
    this.noMatchTitle = 'No matches',
    this.noMatchBody = _noMatchBody,
    this.noEntryChosen = 'Choose an entry to see its details',
    this.noValueChosen = 'Choose a value to read it',
    this.environment = 'Environment',
    this.switchTitle = _switchTitle,
    this.switchBody =
        'The app then uses another server. What you see in it can be out of '
            'date until you reload it.',
    this.switchAction = 'Switch',
    this.cancel = 'Cancel',
    this.switched = _switched,
    this.notSwitched = _notSwitched,
    this.passwordTitle = 'Console locked',
    this.password = 'Password',
    this.showPassword = 'Show password',
    this.hidePassword = 'Hide password',
    this.wrongPassword = 'Wrong password. Try again.',
    this.unlock = 'Unlock',
    this.copy = 'Copy',
    this.copyAll = 'Copy all',
    this.copyCurl = 'Copy as cURL',
    this.copied = 'Copied',
    this.share = 'Share',
    this.request = 'Request',
    this.response = 'Response',
    this.noResponse = 'No response',
    this.status = 'Status',
    this.error = 'Error',
    this.time = 'Time',
    this.duration = 'Duration',
    this.size = 'Size',
    this.source = 'Source',
    this.level = 'Level',
    this.from = 'From',
    this.url = 'URL',
    this.headers = 'Headers',
    this.body = 'Body',
    this.message = 'Message',
    this.stackTrace = 'Stack trace',
    this.value = 'Value',
    this.arguments = 'Arguments',
    this.empty = 'Empty',
    this.notCaptured =
        'Headers and bodies are not kept. Set networkCapture to full to see '
            'them, with secrets hidden.',
  });

  final String title;
  final String search;
  final String clearSearch;
  final String tools;
  final String customTool;
  final String liveValues;
  final String refresh;
  final String Function(String time) readAt;
  final String viewAsText;
  final String viewAsTree;
  final String more;
  final String export;
  final String clear;
  final String cleared;
  final String undo;
  final String lock;
  final String showButton;
  final String hideButton;
  final String openConsole;
  final String closePanel;
  final String Function(int count) newProblems;

  final String all;
  final String problems;
  final String network;
  final String logs;
  final String storage;
  final String navigation;
  final String Function(int count) newEntries;

  final String emptyTitle;
  final String emptyBody;
  final String noProblemsTitle;
  final String noProblemsBody;
  final String noNetworkTitle;
  final String noNetworkBody;
  final String noLogsTitle;
  final String noLogsBody;
  final String noStorageTitle;
  final String noStorageBody;
  final String noNavigationTitle;
  final String noNavigationBody;
  final String noMatchTitle;
  final String Function(String search) noMatchBody;

  final String noEntryChosen;
  final String noValueChosen;

  final String environment;
  final String Function(String name) switchTitle;
  final String switchBody;
  final String switchAction;
  final String cancel;
  final String Function(String name) switched;
  final String Function(String name) notSwitched;

  final String passwordTitle;
  final String password;
  final String showPassword;
  final String hidePassword;
  final String wrongPassword;
  final String unlock;

  final String copy;
  final String copyAll;
  final String copyCurl;
  final String copied;
  final String share;
  final String request;
  final String response;
  final String noResponse;
  final String status;
  final String error;
  final String time;
  final String duration;
  final String size;
  final String source;
  final String level;
  final String from;
  final String url;
  final String headers;
  final String body;
  final String message;
  final String stackTrace;
  final String value;
  final String arguments;
  final String empty;
  final String notCaptured;

  static String _switchTitle(String name) => 'Switch to $name?';
  static String _switched(String name) => 'Now using $name';
  static String _notSwitched(String name) => 'Could not switch to $name.';

  static String _newEntries(int count) =>
      count == 1 ? '1 new entry' : '$count new entries';

  static String _newProblems(int count) =>
      count == 1 ? '1 new problem' : '$count new problems';

  static String _readAt(String time) => 'Read at $time';

  static String _noMatchBody(String search) => 'Nothing contains “$search”.';
}
