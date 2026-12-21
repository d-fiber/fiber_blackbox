// Copyright (C) 2026 Fiber
//
// All rights reserved. This script, including its code and logic, is the
// exclusive property of Fiber. Redistribution, reproduction,
// or modification of any part of this script is strictly prohibited
// without prior written permission from Fiber.
//
// Conditions of use:
// - The code may not be copied, duplicated, or used, in whole or in part,
//   for any purpose without explicit authorization.
// - Redistribution of this code, with or without modification, is not
//   permitted unless expressly agreed upon by Fiber.
// - The name "Fiber" and any associated branding, logos, or
//   trademarks may not be used to endorse or promote derived products
//   or services without prior written approval.
//
// Disclaimer:
// THIS SCRIPT AND ITS CODE ARE PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE, OR NON-INFRINGEMENT. IN NO EVENT SHALL
// Fiber BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING BUT NOT LIMITED TO LOSS OF USE,
// DATA, PROFITS, OR BUSINESS INTERRUPTION) ARISING OUT OF OR RELATED TO THE USE
// OR INABILITY TO USE THIS SCRIPT, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// Unauthorized copying or reproduction of this script, in whole or in part,
// is a violation of applicable intellectual property laws and will result
// in legal action.

import 'package:fiber_services_blackbox/fiber_services_blackbox.dart';
import 'package:material_ui/material_ui.dart';

/// A screen that keeps a caught error on each tap and lists the crashes
/// kept, the latest first.
final class CrashesPage extends StatelessWidget {
  /// The screen of the crashes.
  const CrashesPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Crashes')),
    body: StreamBuilder<List<Crash>>(
      stream: Blackbox.instance.latest(20).stream,
      builder: (context, snapshot) => ListView(
        children: [
          for (final crash in snapshot.data ?? const <Crash>[])
            ListTile(title: Text(crash.type), subtitle: Text(crash.message)),
        ],
      ),
    ),
    floatingActionButton: const FloatingActionButton(
      tooltip: 'Keep an error',
      onPressed: _keepError,
      child: Icon(Icons.bug_report),
    ),
  );

  static void _keepError() => Blackbox.instance.record(const FormatException('The cart could not be read.'));
}
