/// The numbers for an emergency in Nepal. They belong to no feature of
/// WeCan and work without a connection to it.
enum Helpline {
  police('100'),
  child('1098'),
  suicidePrevention('1166');

  const Helpline(this.number);

  final String number;
}
