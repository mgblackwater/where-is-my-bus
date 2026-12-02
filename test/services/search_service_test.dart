import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/models/bus_stop.dart';
import 'package:where_is_my_bus/services/search_service.dart';

BusStop _stop(
  String code,
  String description, {
  String road = 'Some Rd',
  double lat = 1.35,
  double lng = 103.8,
}) => BusStop(
  busStopCode: code,
  roadName: road,
  description: description,
  latitude: lat,
  longitude: lng,
);

void main() {
  final stops = [
    _stop('44229', 'Bt Batok Int', road: 'Bt Batok Ctrl'),
    _stop('44221', 'Opp Blk 123', road: 'Bt Batok West Ave 6'),
    _stop('01012', 'Hotel Grand Pacific', road: 'Victoria St'),
    _stop('44220', 'Blk 120', road: 'Bt Batok West Ave 6'),
    _stop('10009', 'Bt Merah Int', road: 'Bt Merah Ctrl'),
  ];
  final services = ['2', '96', '961', '961M', '963', 'NR1', '10'];

  SearchService service({List<BusStop>? s}) =>
      SearchService(stops: () => s ?? stops, services: () => services);

  List<String> codes(List<SearchResult> r) => r
      .where((x) => x.kind == SearchKind.stop)
      .map((x) => x.stop!.busStopCode)
      .toList();

  List<String> svcs(List<SearchResult> r) => r
      .where((x) => x.kind == SearchKind.service)
      .map((x) => x.serviceNo!)
      .toList();

  test('5-digit code exact match first, then prefix', () {
    final r = service().search('4422');
    expect(codes(r), containsAllInOrder(['44220', '44221', '44229']));

    final exact = service().search('44229');
    expect(codes(exact).first, '44229');
  });

  test('name words in any order', () {
    expect(codes(service().search('pacific grand')), ['01012']);
    expect(codes(service().search('HOTEL')), ['01012']);
  });

  test('"opp blk 123" matches "Opp Blk 123"', () {
    expect(codes(service().search('opp blk 123')), ['44221']);
    expect(codes(service().search('opposite block 123')), ['44221']);
  });

  test('"bt batok int" matches "Bt Batok Int"', () {
    expect(codes(service().search('bt batok int')).first, '44229');
    expect(codes(service().search('bukit batok interchange')).first, '44229');
  });

  test('road name matches', () {
    expect(codes(service().search('victoria street')), ['01012']);
    expect(
      codes(service().search('batok west')),
      unorderedEquals(['44221', '44220']),
    );
  });

  test(
    'service "961" exact and "96" prefix lists services first when query is digits ≤ 4',
    () {
      final r = service().search('961');
      expect(r.first.kind, SearchKind.service);
      expect(svcs(r).first, '961');
      expect(svcs(r), contains('961M'));

      final p = service().search('96');
      expect(p.first.kind, SearchKind.service);
      expect(svcs(p), ['96', '961', '961M', '963']);
    },
  );

  test('"961m" matches 961M', () {
    expect(svcs(service().search('961m')), ['961M']);
    expect(svcs(service().search('nr1')), ['NR1']);
  });

  test('stops come first for a name query', () {
    final r = service().search('bt');
    expect(r.first.kind, SearchKind.stop);
  });

  test('blank or symbols returns []', () {
    expect(service().search(''), isEmpty);
    expect(service().search('   '), isEmpty);
    expect(service().search('!@#.,'), isEmpty);
  });

  test('never more than 50', () {
    final many = [
      for (var i = 0; i < 120; i++)
        _stop('5${i.toString().padLeft(4, '0')}', 'Blk $i'),
    ];
    expect(service(s: many).search('blk'), hasLength(50));
  });

  test('sorted by distance when lat/lng given', () {
    final near = [
      _stop('20001', 'Blk 1 Far', lat: 1.40, lng: 103.80),
      _stop('20002', 'Blk 2 Near', lat: 1.3501, lng: 103.80),
      _stop('20003', 'Blk 3 Mid', lat: 1.36, lng: 103.80),
    ];
    final r = service(s: near).search('blk', lat: 1.35, lng: 103.80);
    expect(codes(r), ['20002', '20003', '20001']);
    expect(r.first.distanceM, lessThan(20));
  });

  test('normalise expands short forms both ways', () {
    expect(SearchService.normalise('Opp. Blk 123!'), 'opp blk 123');
    expect(SearchService.normalise('Opposite Block 123'), 'opp blk 123');
    expect(SearchService.normalise('Bukit Batok Centre'), 'bt batok ctr');
    expect(SearchService.normalise('Jalan Bt Ctrl Stn'), 'jln bt ctr stn');
  });
}
