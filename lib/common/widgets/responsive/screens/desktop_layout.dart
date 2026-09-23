import 'package:flutter/material.dart';

import '../../layouts/headers/t_header.dart';
import '../../layouts/sidebars/sidebar.dart';

/// Widget for the desktop layout
class DesktopLayout extends StatelessWidget {
  DesktopLayout({super.key, this.body});

  /// Widget to be displayed as the body of the desktop layout
  final Widget? body;

  /// Key for the scaffold widget
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        key: scaffoldKey,
        body: LayoutBuilder(
          builder: (context, constraints) {
            // Sidebar ekranın 1/6'sı; tablet görünümü kapalı olduğundan dar
            // ekranlarda menü yazıları sığsın diye en az 220px.
            final sidebarWidth = constraints.maxWidth / 6 < 220 ? 220.0 : constraints.maxWidth / 6;
            return Row(
              children: [
                SizedBox(width: sidebarWidth, child: const TSidebar()), // Sidebar
                Expanded(
                  child: Column(
                    children: [
                      THeader(scaffoldKey: scaffoldKey), // Header
                      Expanded(child: body ?? Container()), // Body
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
