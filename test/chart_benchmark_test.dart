import 'package:flutter_test/flutter_test.dart';
import 'package:tenun_core/core/data_sampler.dart';

void main() {
  test('auto sampler bounds a large series and preserves its endpoints', () {
    final data = List<double>.generate(50000, (index) => index.toDouble());

    final sampled = DoubleListSampler.auto(data, 500);

    expect(sampled, isNotEmpty);
    expect(sampled.length, lessThanOrEqualTo(500));
    expect(sampled.first, data.first);
    expect(sampled.last, data.last);
    expect(sampled.every((value) => value.isFinite), isTrue);
  });
}
