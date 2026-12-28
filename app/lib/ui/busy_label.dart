import 'package:material_ui/material_ui.dart';

/// The label of a button, giving way to a turning circle while its action runs. The button keeps
/// its size.
class BusyLabel extends StatelessWidget {
  const BusyLabel(this.label, {super.key, required this.busy});

  final String label;
  final bool busy;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      Visibility.maintain(
        visible: !busy,
        child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
      ),
      if (busy)
        const SizedBox.square(
          dimension: 18,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
    ],
  );
}
