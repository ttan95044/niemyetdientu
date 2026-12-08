import 'package:flutter_test/flutter_test.dart';
import 'package:niemyetdientu/service/category_visit_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('stores visit counts independently for each category code', () async {
    expect(await CategoryVisitService.increment('CAT-A'), 1);
    expect(await CategoryVisitService.increment('CAT-A'), 2);
    expect(await CategoryVisitService.increment('CAT-B'), 1);

    expect(await CategoryVisitService.getCount('CAT-A'), 2);
    expect(await CategoryVisitService.getCount('CAT-B'), 1);
    expect(await CategoryVisitService.getCount('CAT-C'), 0);
  });

  test(
    'stores all available category codes, including unvisited codes',
    () async {
      await CategoryVisitService.saveCodes(['CAT-A', 'CAT-B', 'CAT-A', ' ']);

      expect(await CategoryVisitService.getSavedCodes(), ['CAT-A', 'CAT-B']);
    },
  );
}
