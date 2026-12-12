//Adam Montgomery 11/30/2026
//This file was created with the help of Claude code!
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tether_social/theme/TetherTheme.dart';
import 'package:tether_social/viewmodels/ViewPostsViewModel.dart';
import 'package:tether_social/views/DiscoverPostsView.dart';

import 'view_posts_view_model_test.dart' show FakeAudioService, FakePlayer, page;

//to run test:
//flutter test test/discover_posts_view_test.dart

void main() {
  late FakePlayer player;
  late ViewPostsViewModel vm;

  Future<void> pumpFeed(WidgetTester tester) async {
    player = FakePlayer();
    vm = ViewPostsViewModel(
      FakeAudioService([page(['a', 'b'], hasMore: false)]),
      playerFactory: () => player,
    );
    await tester.pumpWidget(MaterialApp(
      theme: TetherTheme.dark,
      home: Scaffold(body: DiscoverPostsView(viewModel: vm)),
    ));
    await tester.pumpAndSettle();
  }

  Slider sliderAt(WidgetTester tester, int index) =>
      tester.widgetList<Slider>(find.byType(Slider)).elementAt(index);

  testWidgets('every post has an idle scrub bar before anything plays', (tester) async {
    await pumpFeed(tester);

    expect(find.byType(Slider), findsNWidgets(2));
    expect(sliderAt(tester, 0).onChanged, isNull); // disabled
    expect(find.text('--:--'), findsNWidgets(2));
  });

  testWidgets('the playing post shows live time and can be dragged to seek', (tester) async {
    await pumpFeed(tester);

    await tester.tap(find.byTooltip('Play').first);
    await tester.pumpAndSettle();
    player.durationController.add(const Duration(minutes: 3, seconds: 48));
    player.positionController.add(const Duration(seconds: 72));
    await tester.pumpAndSettle();

    expect(find.text('1:12'), findsOneWidget);
    expect(find.text('3:48'), findsOneWidget);
    expect(sliderAt(tester, 0).onChanged, isNotNull); // live
    expect(sliderAt(tester, 1).onChanged, isNull); // other post stays idle

    // Drag the first slider's thumb to the far right end.
    await tester.drag(find.byType(Slider).first, const Offset(1000, 0));
    await tester.pumpAndSettle();
    expect(player.log.last, 'seek 228s');
    expect(find.text('3:48'), findsNWidgets(2)); // elapsed now equals total
  });
}
