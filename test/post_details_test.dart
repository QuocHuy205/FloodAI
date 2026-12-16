import 'package:flood_ai/features/weather/repositories/weather_selection_store.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flood_ai/app/app.dart';
import 'package:flood_ai/app/app_dependencies.dart';
import 'package:flood_ai/core/config/app_config.dart';
import 'package:flood_ai/core/network/api_client.dart';
import 'package:flood_ai/core/network/api_exception.dart';
import 'package:flood_ai/core/theme/app_theme.dart';
import 'package:flood_ai/features/auth/models/account.dart';
import 'package:flood_ai/features/community/view_models/post_comments_view_model.dart';
import 'package:flood_ai/features/community/view_models/post_details_view_model.dart';
import 'package:flood_ai/features/community/view_models/my_comments_view_model.dart';
import 'package:flood_ai/features/community/view_models/report_view_model.dart';
import 'package:flood_ai/features/community/views/post_details_view.dart';
import 'package:flood_ai/features/community/views/post_image_view.dart';
import 'package:flood_ai/shared/widgets/app_bottom_navigation.dart';
import 'support/fixtures.dart';

Map<String, Object?> detailPost({bool photo = false}) => {
  ...postJson,
  'title': 'Bài viết chi tiết',
  'moderationStatus': 'APPROVED',
  'publishedAt': '2026-11-27T10:30:00Z',
  'media': photo
      ? [
          {'id': 101, 'mediaType': 'image/jpeg', 'sortOrder': 0},
        ]
      : [],
};
Map<String, Object?> comment(
  int id, {
  int owner = 8,
  int postId = 23,
  String status = 'APPROVED',
}) => {
  'id': id,
  'postId': postId,
  'author': {'id': owner, 'displayName': owner == 7 ? 'Tôi' : 'Người đọc'},
  'content': 'Bình luận $id',
  'moderationStatus': status,
  'createdAt': '2026-11-27T11:00:00Z',
  'publishedAt': status == 'APPROVED' ? '2026-11-27T11:00:00Z' : null,
  'moderationReason': null,
};
http.Response commentsPage(
  List<Object?> items, {
  int page = 1,
  bool next = false,
}) => jsonReply(
  jsonEncode({
    'page': page,
    'pageSize': 20,
    'hasNextPage': next,
    'items': items,
  }),
  200,
);
Future<void> flush() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

class Harness {
  Harness(
    Future<http.Response> Function(http.Request) handler, {
    bool signedIn = false,
  }) {
    dependencies = AppDependencies(
      ApiClient(
        AppConfig('http://localhost:5289'),
        transport: MockClient(handler),
      ),
      locationStore: MemoryWeatherSelectionStore(),
      store: MemoryTokenStore(),
    );
    dependencies.session.restoring = false;
    if (signedIn) {
      dependencies.session.user = Account.fromJson(accountJson);
      dependencies.api.token = 'fixture';
    }
    model = PostCommentsViewModel(
      23,
      dependencies.community,
      dependencies.session,
      postAvailable: () => available,
    );
  }
  bool available = true;
  late final AppDependencies dependencies;
  late final PostCommentsViewModel model;
  void dispose() {
    model.dispose();
    dependencies.dispose();
  }
}

Future<void> show(
  WidgetTester tester,
  Finder finder, {
  double delta = 260,
}) async {
  final scroll = find
      .descendant(
        of: find.byType(CustomScrollView),
        matching: find.byType(Scrollable),
      )
      .first;
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      delta,
      scrollable: scroll,
      maxScrolls: 40,
    );
  }
  await tester.pumpAndSettle();
  await Scrollable.ensureVisible(tester.element(finder), alignment: .5);
  await tester.pumpAndSettle();
}

void main() {
  test(
    'public pagination validates post/status, deduplicates and retries same page',
    () async {
      var fail = true;
      final requested = <int>[];
      final h = Harness((r) async {
        expect(r.headers['Authorization'], isNull);
        final page = int.parse(r.url.queryParameters['page']!);
        requested.add(page);
        if (page == 1) return commentsPage([comment(1)], next: true);
        if (fail) {
          fail = false;
          return jsonReply('{}', 503);
        }
        return commentsPage([comment(1), comment(2)], page: 2);
      });
      await h.model.refresh();
      await h.model.next();
      expect(h.model.comments.length, 1);
      expect(h.model.pageError, isNotNull);
      expect(h.model.error, isNull);
      await h.model.next();
      await h.model.next();
      expect(requested, [1, 2, 2]);
      expect(h.model.comments.map((c) => c.id), [1, 2]);
      h.dispose();
    },
  );
  for (final wrongPost in [false, true]) {
    test(
      'rejects ${wrongPost ? 'other-post' : 'pending'} public comments',
      () async {
        final h = Harness(
          (r) async => commentsPage([
            comment(
              1,
              postId: wrongPost ? 24 : 23,
              status: wrongPost ? 'APPROVED' : 'PENDING',
            ),
          ]),
        );
        await h.model.refresh();
        expect(h.model.comments, isEmpty);
        expect(h.model.error!.kind, ApiErrorKind.invalidResponse);
        h.dispose();
      },
    );
  }
  test(
    'late public pages cannot overwrite refresh and 404 removes stale rows',
    () async {
      final pending = Completer<http.Response>();
      var calls = 0, missing = false;
      final h = Harness((r) async {
        if (++calls == 2) return pending.future;
        return missing
            ? jsonReply('{}', 404)
            : commentsPage([comment(calls)], next: true);
      });
      await h.model.refresh();
      final next = h.model.next();
      await flush();
      await h.model.refresh();
      pending.complete(commentsPage([comment(2)], page: 2));
      await next;
      expect(h.model.comments.single.id, 3);
      missing = true;
      await h.model.refresh();
      expect(h.model.comments, isEmpty);
      expect(h.model.error!.statusCode, 404);
      h.dispose();
    },
  );
  for (final status in ['APPROVED', 'PENDING']) {
    test(
      'send respects $status receipt and keeps own result outside incomplete public page',
      () async {
        final h = Harness(
          (r) async => r.method == 'POST'
              ? jsonReply(
                  jsonEncode(comment(42, owner: 7, status: status)),
                  201,
                )
              : commentsPage([comment(1)], next: true),
          signedIn: true,
        );
        final result = await h.model.submit('Tin mới');
        await flush();
        expect(result!.status, status);
        expect(h.model.ownSubmissions.single.id, 42);
        expect(h.model.comments.map((c) => c.id), [1]);
        expect(
          h.model.receipt,
          contains(status == 'PENDING' ? 'để duyệt' : 'được công khai'),
        );
        h.dispose();
      },
    );
  }
  test(
    'owned receipt disappears from extra section when loaded publicly; private recheck updates moderation',
    () async {
      var public = false, hidden = false;
      final h = Harness((r) async {
        if (r.method == 'POST') {
          return jsonReply(
            jsonEncode(comment(42, owner: 7, status: 'PENDING')),
            201,
          );
        }
        if (r.url.path.endsWith('/me/comments/42')) {
          return jsonReply(
            jsonEncode(
              comment(42, owner: 7, status: hidden ? 'HIDDEN' : 'APPROVED'),
            ),
            200,
          );
        }
        return commentsPage(public ? [comment(42, owner: 7)] : []);
      }, signedIn: true);
      await h.model.submit('Tin mới');
      await flush();
      await h.model.refreshOwn();
      expect(h.model.ownSubmissions.single.status, 'APPROVED');
      public = true;
      await h.model.refresh();
      expect(h.model.ownSubmissions, isEmpty);
      public = false;
      hidden = true;
      await h.model.refresh();
      expect(h.model.ownSubmissions.single.status, 'HIDDEN');
      h.dispose();
    },
  );
  test(
    'ambiguous send blocks duplicates; validation failure allows retry',
    () async {
      var writes = 0;
      final h = Harness((r) async {
        writes++;
        return jsonReply('{}', writes == 1 ? 400 : 503);
      }, signedIn: true);
      await h.model.submit('   ');
      expect(writes, 0);
      await h.model.submit('Tin');
      expect(h.model.uncertain, false);
      await h.model.submit('Tin');
      expect(h.model.uncertain, true);
      await h.model.submit('Tin');
      expect(writes, 2);
      h.dispose();
    },
  );
  test(
    'double submit, logout and dispose never publish a private receipt to a new session',
    () async {
      final pending = Completer<http.Response>();
      var writes = 0;
      final h = Harness((r) async {
        writes++;
        return pending.future;
      }, signedIn: true);
      final send = h.model.submit('Tin');
      await h.model.submit('Tin');
      await flush();
      expect(writes, 1);
      await h.dependencies.session.clear();
      pending.complete(
        jsonReply(jsonEncode(comment(42, owner: 7, status: 'PENDING')), 201),
      );
      await send;
      expect(h.model.ownSubmissions, isEmpty);
      expect(h.model.receipt, isNull);
      h.dispose();
    },
  );
  test(
    'guest or unavailable post cannot send; mismatched reply is private and uncertain',
    () async {
      var writes = 0;
      final guest = Harness((r) async {
        writes++;
        return jsonReply('{}', 500);
      });
      await guest.model.submit('Tin');
      expect(writes, 0);
      guest.dispose();
      final h = Harness((r) async {
        writes++;
        return jsonReply(jsonEncode(comment(42, owner: 99)), 201);
      }, signedIn: true);
      h.available = false;
      await h.model.submit('Tin');
      expect(writes, 0);
      h.available = true;
      await h.model.submit('Tin');
      expect(h.model.ownSubmissions, isEmpty);
      expect(h.model.uncertain, true);
      h.dispose();
    },
  );
  test(
    'comment report sends only commentId and preserves reported content',
    () async {
      Map<String, dynamic>? body;
      final h = Harness((r) async {
        body = jsonDecode(r.body);
        return jsonReply('{"id":2,"status":"PENDING"}', 201);
      }, signedIn: true);
      final report = ReportViewModel(
        null,
        h.dependencies.community,
        () => true,
        commentId: 9,
      );
      await report.submit('Lý do');
      expect(body!['commentId'], 9);
      expect(body!['postId'], isNull);
      expect(report.sent, true);
      report.dispose();
      h.dispose();
    },
  );
  test(
    'post and area load separately; detail refresh never keeps removed content',
    () async {
      var missing = false;
      final h = Harness((r) async {
        if (r.url.path.endsWith('/areas')) {
          return jsonReply(jsonEncode([areaJson(1)]), 200);
        }
        return missing
            ? jsonReply('{}', 404)
            : jsonReply(jsonEncode(detailPost()), 200);
      });
      final details = PostDetailsViewModel(
        23,
        h.dependencies.community,
        areas: h.dependencies.areas,
      );
      await details.refresh();
      await flush();
      expect(details.areaName, 'Khu vực 1');
      missing = true;
      await details.refresh();
      expect(details.post, isNull);
      expect(details.error!.statusCode, 404);
      details.dispose();
      h.dispose();
    },
  );

  testWidgets(
    'detail remains readable on comments failure, retry and guest sign-in are independent',
    (tester) async {
      var fail = true, signIns = 0;
      final h = Harness((r) async {
        if (r.url.path.endsWith('/areas')) {
          return jsonReply(jsonEncode([areaJson(1)]), 200);
        }
        if (r.url.path.endsWith('/comments')) {
          return fail ? jsonReply('{}', 503) : commentsPage([comment(1)]);
        }
        return jsonReply(jsonEncode(detailPost()), 200);
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: PostDetailsView(
            postId: 23,
            repository: h.dependencies.community,
            areas: h.dependencies.areas,
            session: h.dependencies.session,
            onSignIn: () => signIns++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Bài viết chi tiết'), findsOneWidget);
      await show(tester, find.text('Thử lại'));
      fail = false;
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();
      expect(find.text('Bình luận 1'), findsOneWidget);
      await show(tester, find.text('Đăng nhập'));
      await tester.tap(find.text('Đăng nhập'));
      await tester.pumpAndSettle();
      expect(signIns, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      h.dispose();
    },
  );

  testWidgets(
    'approved submit clears input and never says waiting; report targets comment',
    (tester) async {
      var sent = false;
      var sends = 0;
      Map<String, dynamic>? reportBody;
      final h = Harness((r) async {
        if (r.url.path.endsWith('/areas')) {
          return jsonReply(jsonEncode([areaJson(1)]), 200);
        }
        if (r.url.path.endsWith('/content-reports')) {
          reportBody = jsonDecode(r.body);
          return jsonReply('{"id":2,"status":"PENDING"}', 201);
        }
        if (r.url.path.endsWith('/comments')) {
          if (r.method == 'POST') {
            sent = true;
            sends++;
            return jsonReply(jsonEncode(comment(42, owner: 7)), 201);
          }
          return commentsPage([comment(1), if (sent) comment(42, owner: 7)]);
        }
        return jsonReply(jsonEncode(detailPost()), 200);
      }, signedIn: true);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: PostDetailsView(
            postId: 23,
            repository: h.dependencies.community,
            areas: h.dependencies.areas,
            session: h.dependencies.session,
            onSignIn: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await show(tester, find.byKey(const ValueKey('comment-input')));
      await tester.enterText(
        find.byKey(const ValueKey('comment-input')),
        'Tin mới',
      );
      await show(tester, find.byKey(const ValueKey('comment-submit')));
      await tester.tap(find.byKey(const ValueKey('comment-submit')));
      await tester.pumpAndSettle();
      expect(sent, true);
      expect(
        find.textContaining('Bình luận đã được công khai.'),
        findsOneWidget,
      );
      expect(find.text('Chờ duyệt'), findsNothing);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('comment-input')))
            .controller!
            .text,
        isEmpty,
      );
      await show(tester, find.byKey(const ValueKey('comment-input')));
      await tester.enterText(
        find.byKey(const ValueKey('comment-input')),
        'Tin tiếp theo',
      );
      await show(tester, find.byKey(const ValueKey('comment-submit')));
      await tester.tap(find.byKey(const ValueKey('comment-submit')));
      await tester.pumpAndSettle();
      expect(sends, 2);
      await show(tester, find.byTooltip('Tùy chọn bình luận 1'), delta: -260);
      await tester.tap(find.byTooltip('Tùy chọn bình luận 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Báo cáo bình luận'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('report-reason')),
        'Lý do',
      );
      await tester.tap(find.text('Gửi báo cáo'));
      await tester.pumpAndSettle();
      expect(reportBody!['commentId'], 1);
      expect(reportBody!['postId'], isNull);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      h.dispose();
    },
  );

  testWidgets(
    'photo opens zoom route; bottom bar and back keep community destination',
    (tester) async {
      final image = await rootBundle.load('assets/weather/cloudy.jpg');
      final h = Harness((r) async {
        if (r.url.path.endsWith('/areas')) {
          return jsonReply(jsonEncode([areaJson(1)]), 200);
        }
        if (r.url.path.endsWith('/followed-areas')) return jsonReply('[]', 200);
        if (r.url.path.endsWith('/media/101')) {
          return http.Response.bytes(
            image.buffer.asUint8List(image.offsetInBytes, image.lengthInBytes),
            200,
          );
        }
        if (r.url.path.endsWith('/comments')) return commentsPage([]);
        if (r.url.path.endsWith('/posts/23')) {
          return jsonReply(jsonEncode(detailPost(photo: true)), 200);
        }
        return commentsPage([detailPost(photo: true)]);
      });
      await tester.pumpWidget(FloodAiApp(dependencies: h.dependencies));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tab-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('community-area')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('area-result-1')));
      await tester.pumpAndSettle();
      await show(tester, find.byKey(const ValueKey('post-preview-23')));
      await tester.tap(find.byKey(const ValueKey('post-preview-23')));
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();
      final photo = find.bySemanticsLabel('Xem ảnh đính kèm toàn màn hình');
      final semantics = tester.ensureSemantics();
      await tester.pump();
      await show(tester, photo);
      await tester.tap(photo);
      semantics.dispose();
      await tester.pumpAndSettle();
      expect(find.byType(PostImageView), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(find.byType(AppBottomNavigation), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomNavigation), findsNothing);
      expect(find.text('Bài viết'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomNavigation), findsOneWidget);
      expect(
        tester
            .widget<AppBottomNavigation>(find.byType(AppBottomNavigation))
            .selectedIndex,
        2,
      );
      expect(find.text('Cộng đồng').first, findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      h.dispose();
    },
  );

  test('private status rechecks ignore out-of-order results', () async {
    final pending = Completer<http.Response>();
    var ownReads = 0;
    final h = Harness((r) async {
      if (r.method == 'POST') {
        return jsonReply(
          jsonEncode(comment(42, owner: 7, status: 'PENDING')),
          201,
        );
      }
      if (r.url.path.contains('/me/comments/')) {
        if (++ownReads == 1) return pending.future;
        return jsonReply(
          jsonEncode(comment(42, owner: 7, status: 'HIDDEN')),
          200,
        );
      }
      return commentsPage([]);
    }, signedIn: true);
    await h.model.submit('Tin');
    await flush();
    final old = h.model.refreshOwn();
    await flush();
    await h.model.refreshOwn();
    pending.complete(
      jsonReply(jsonEncode(comment(42, owner: 7, status: 'PENDING')), 200),
    );
    await old;
    expect(h.model.ownSubmissions.single.status, 'HIDDEN');
    h.dispose();
  });

  test('my comments never accepts another owner response', () async {
    final h = Harness(
      (r) async => commentsPage([comment(1, owner: 99)]),
      signedIn: true,
    );
    final private = MyCommentsViewModel(h.dependencies.community, 7);
    await private.refresh();
    expect(private.comments, isEmpty);
    expect(private.error, isNotNull);
    private.dispose();
    h.dispose();
  });

  testWidgets('comments 404 hides stale post and composer until revalidated', (
    tester,
  ) async {
    final h = Harness((r) async {
      if (r.url.path.endsWith('/comments')) return jsonReply('{}', 404);
      if (r.url.path.endsWith('/areas')) {
        return jsonReply(jsonEncode([areaJson(1)]), 200);
      }
      return jsonReply(jsonEncode(detailPost()), 200);
    }, signedIn: true);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: PostDetailsView(
          postId: 23,
          repository: h.dependencies.community,
          areas: h.dependencies.areas,
          session: h.dependencies.session,
          onSignIn: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bài viết không còn khả dụng'), findsOneWidget);
    expect(find.byKey(const ValueKey('comment-input')), findsNothing);
    expect(find.text('Bài viết chi tiết'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    h.dispose();
  });

  testWidgets(
    'pending receipt and draft are private and disappear after logout',
    (tester) async {
      final h = Harness((r) async {
        if (r.url.path.endsWith('/comments')) {
          return r.method == 'POST'
              ? jsonReply(
                  jsonEncode(comment(42, owner: 7, status: 'PENDING')),
                  201,
                )
              : commentsPage([]);
        }
        if (r.url.path.endsWith('/areas')) {
          return jsonReply(jsonEncode([areaJson(1)]), 200);
        }
        return jsonReply(jsonEncode(detailPost()), 200);
      }, signedIn: true);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: PostDetailsView(
            postId: 23,
            repository: h.dependencies.community,
            areas: h.dependencies.areas,
            session: h.dependencies.session,
            onSignIn: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await show(tester, find.byKey(const ValueKey('comment-input')));
      await tester.enterText(
        find.byKey(const ValueKey('comment-input')),
        'Nội dung riêng',
      );
      await show(tester, find.byKey(const ValueKey('comment-submit')));
      await tester.tap(find.byKey(const ValueKey('comment-submit')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('own-comment-42')), findsOneWidget);
      expect(find.byKey(const ValueKey('public-comment-42')), findsNothing);
      await h.dependencies.session.clear();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('own-comment-42')), findsNothing);
      expect(find.text('Đã gửi bình luận để duyệt.'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      h.dispose();
    },
  );

  testWidgets(
    'Android Back protects the comment draft and restores feed scroll',
    (tester) async {
      final h = Harness((r) async {
        if (r.url.path.endsWith('/areas')) {
          return jsonReply(jsonEncode([areaJson(1)]), 200);
        }
        if (r.url.path.endsWith('/followed-areas')) return jsonReply('[]', 200);
        if (r.url.path.endsWith('/comments')) return commentsPage([]);
        if (r.url.path.endsWith('/posts/23')) {
          return jsonReply(jsonEncode(detailPost()), 200);
        }
        return commentsPage([
          for (final id in [21, 22, 23, 24, 25]) {...detailPost(), 'id': id},
        ]);
      }, signedIn: true);
      await tester.pumpWidget(FloodAiApp(dependencies: h.dependencies));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tab-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('community-area')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('area-result-1')));
      await tester.pumpAndSettle();
      await show(tester, find.byKey(const ValueKey('post-preview-23')));
      final feedScroll = find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      final offset = tester.state<ScrollableState>(feedScroll).position.pixels;
      await tester.tap(find.byKey(const ValueKey('post-preview-23')));
      await tester.pumpAndSettle();
      await show(tester, find.byKey(const ValueKey('comment-input')));
      await tester.enterText(
        find.byKey(const ValueKey('comment-input')),
        'Bản nháp',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomNavigation), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Bỏ nội dung bình luận?'), findsOneWidget);
      await tester.tap(find.text('Ở lại'));
      await tester.pumpAndSettle();
      expect(find.text('Bản nháp'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bỏ nội dung'));
      await tester.pumpAndSettle();
      final restored = find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      expect(
        tester.state<ScrollableState>(restored).position.pixels,
        closeTo(offset, 1),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      h.dispose();
    },
  );

  for (final size in [
    const Size(390, 844),
    const Size(320, 640),
    const Size(768, 1024),
  ]) {
    testWidgets(
      'comments wrap and composer is reachable at 2x with keyboard $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.view.viewInsets = const FakeViewPadding(bottom: 220);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetViewInsets);
        final h = Harness((r) async {
          if (r.url.path.endsWith('/areas')) {
            return jsonReply(jsonEncode([areaJson(1)]), 200);
          }
          if (r.url.path.endsWith('/comments')) {
            return commentsPage([comment(1), comment(2)]);
          }
          return jsonReply(jsonEncode(detailPost()), 200);
        }, signedIn: true);
        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: Scaffold(
              bottomNavigationBar: AppBottomNavigation(
                selectedIndex: 2,
                onSelected: (_) {},
              ),
              body: PostDetailsView(
                postId: 23,
                repository: h.dependencies.community,
                areas: h.dependencies.areas,
                session: h.dependencies.session,
                onSignIn: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await show(tester, find.byKey(const ValueKey('comment-submit')));
        expect(
          tester.getRect(find.byKey(const ValueKey('comment-submit'))).bottom,
          lessThanOrEqualTo(size.height - 220),
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        h.dispose();
      },
    );
  }
}
