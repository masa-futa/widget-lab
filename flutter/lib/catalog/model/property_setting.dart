import 'package:widget_lab/catalog/model/control_value.dart';

/// プロパティの名前ごとの設定を読む・変える。
extension PropertySettings on Map<String, PropertySetting> {
  /// [name] が ON か。設定がなければ OFF。
  bool isOn(String name) => this[name]?.on ?? false;

  /// [names] を全部 OFF にした設定。値は覚えておく。設定がない名前は飛ばす。
  Map<String, PropertySetting> withOff(Iterable<String> names) => {
    ...this,
    for (final name in names)
      if (this[name] case final setting?) name: setting.copyWith(on: false),
  };
}

/// 1つのプロパティの今の設定。OFF にしても [value] は覚えておく。
final class PropertySetting {
  const PropertySetting({required this.on, required this.value});

  final bool on;
  final ControlValue value;

  PropertySetting copyWith({bool? on, ControlValue? value}) =>
      PropertySetting(on: on ?? this.on, value: value ?? this.value);

  @override
  bool operator ==(Object other) =>
      other is PropertySetting && other.on == on && other.value == value;

  @override
  int get hashCode => Object.hash(on, value);

  @override
  String toString() => 'PropertySetting(on: $on, value: $value)';
}
