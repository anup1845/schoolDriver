import '../../core/base/base_view_model.dart';
import '../../core/network/result.dart';
import '../../data/models/school.dart';
import '../../data/repositories/school_repository.dart';

enum SchoolStep { country, city, school }

/// Country → city → school. Each choice loads the next list.
class SchoolPickerViewModel extends BaseViewModel {
  SchoolPickerViewModel(this._schools);

  final SchoolRepository _schools;

  Country? _country;
  City? _city;
  Country? get country => _country;
  City? get city => _city;

  List<Country> _countries = const [];
  List<City> _cities = const [];
  List<School> _schoolList = const [];

  String _query = '';
  bool _saving = false;

  /// Goes up with every load and every step back, so a slow answer for a
  /// list the driver has left is ignored.
  int _request = 0;

  SchoolStep get step => _city != null
      ? SchoolStep.school
      : _country != null
      ? SchoolStep.city
      : SchoolStep.country;

  List<Country> get countries => _matching(_countries, (c) => c.name);
  List<City> get cities => _matching(_cities, (c) => c.name);
  List<School> get schools => _matching(_schoolList, (s) => s.name);

  /// How many entries this step has, before searching.
  int get total => switch (step) {
    SchoolStep.country => _countries.length,
    SchoolStep.city => _cities.length,
    SchoolStep.school => _schoolList.length,
  };

  void search(String query) {
    _query = query.trim().toLowerCase();
    notify();
  }

  /// Loads the list of the current step (also used by "Retry").
  Future<void> load() => switch (step) {
    SchoolStep.country => _load(
      _schools.getCountries,
      (items) => _countries = items,
    ),
    SchoolStep.city => _load(
      () => _schools.getCities(_country!.id),
      (items) => _cities = items,
    ),
    SchoolStep.school => _load(
      () => _schools.getSchools(_city!.id),
      (items) => _schoolList = items,
    ),
  };

  Future<void> selectCountry(Country country) {
    _country = country;
    _cities = const [];
    _query = '';
    return load();
  }

  Future<void> selectCity(City city) {
    _city = city;
    _schoolList = const [];
    _query = '';
    return load();
  }

  /// Saves the school. Returns `false` for a second tap while saving.
  Future<bool> selectSchool(School school) async {
    if (_saving) return false;
    _saving = true;
    await _schools.select(school);
    return true;
  }

  /// One step back. The previous list is still there, no reload needed.
  void back() {
    if (step == SchoolStep.country) return;
    _request++;
    _query = '';
    if (_city != null) {
      _city = null;
    } else {
      _country = null;
    }
    setError(null);
    setBusy(false);
  }

  Future<void> _load<T>(
    Future<Result<List<T>>> Function() fetch,
    void Function(List<T> items) store,
  ) async {
    final request = ++_request;
    setError(null);
    setBusy(true);
    final result = await fetch();
    if (request != _request) return;
    switch (result) {
      case Success(:final data):
        store(data);
      case Failure(:final error):
        setError(error);
    }
    setBusy(false);
  }

  List<T> _matching<T>(List<T> items, String Function(T) name) => _query.isEmpty
      ? items
      : items.where((i) => name(i).toLowerCase().contains(_query)).toList();
}
