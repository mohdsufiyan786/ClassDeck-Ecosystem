import 'package:flutter/material.dart';

class NoteverseIndexedStack extends StatelessWidget {
  const NoteverseIndexedStack({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        for (int i = 0; i < children.length; i++)
          Offstage(
            offstage: i != index,
            child: FocusScope(
              canRequestFocus: i == index,
              descendantsAreFocusable: i == index,
              child: TickerMode(enabled: i == index, child: children[i]),
            ),
          ),
      ],
    );
  }
}
