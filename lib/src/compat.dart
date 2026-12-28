/// Old Logarte names, kept for one release so an app can migrate in steps.
///
/// Named parameters are not covered: `LogarteMagicalTap(logarte: ...)` must
/// become `NetraMagicalTap(netra: ...)`.
library netra.compat;

import 'package:netra/src/channels/netra_dio_interceptor.dart';
import 'package:netra/src/channels/netra_navigator_observer.dart';
import 'package:netra/src/console/netra_dashboard_screen.dart';
import 'package:netra/src/console/netra_magical_tap.dart';
import 'package:netra/src/models/netra_entry.dart';
import 'package:netra/src/netra.dart';

@Deprecated('Use Netra instead')
typedef Logarte = Netra;

@Deprecated('Use NetraDioInterceptor instead')
typedef LogarteDioInterceptor = NetraDioInterceptor;

@Deprecated('Use NetraNavigatorObserver instead')
typedef LogarteNavigatorObserver = NetraNavigatorObserver;

@Deprecated('Use NetraMagicalTap instead')
typedef LogarteMagicalTap = NetraMagicalTap;

@Deprecated('Use NetraDashboardScreen instead')
typedef LogarteDashboardScreen = NetraDashboardScreen;

@Deprecated('Use NetraEntry instead')
typedef LogarteEntry = NetraEntry;

@Deprecated('Use PlainNetraEntry instead')
typedef PlainLogarteEntry = PlainNetraEntry;

@Deprecated('Use NavigatorNetraEntry instead')
typedef NavigatorLogarteEntry = NavigatorNetraEntry;

@Deprecated('Use DatabaseNetraEntry instead')
typedef DatabaseLogarteEntry = DatabaseNetraEntry;

@Deprecated('Use NetworkNetraEntry instead')
typedef NetworkLogarteEntry = NetworkNetraEntry;

@Deprecated('Use NetworkRequestNetraEntry instead')
typedef NetworkRequestLogarteEntry = NetworkRequestNetraEntry;

@Deprecated('Use NetworkResponseNetraEntry instead')
typedef NetworkResponseLogarteEntry = NetworkResponseNetraEntry;
