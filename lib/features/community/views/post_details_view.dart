import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/navigation/leave_guard.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/mobile_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/data_state.dart';
import '../../../shared/widgets/fluid_web.dart';
import '../../areas/repositories/areas_repository.dart';
import '../repositories/community_repository.dart';
import '../view_models/post_details_view_model.dart';
import '../view_models/post_comments_view_model.dart';
import 'my_comments_view.dart';
import 'post_image_view.dart';
import 'report_post_dialog.dart';
import 'widgets/comment_tile.dart';
import 'widgets/comment_form.dart';
import 'widgets/post_detail_content.dart';

class PostDetailsView extends StatefulWidget {
  const PostDetailsView({
    super.key,
    required this.postId,
    required this.repository,
    required this.areas,
    required this.session,
    required this.onSignIn,
    this.registerLeaveGuard,
  });
  final int postId;
  final CommunityRepository repository;
  final AreasRepository areas;
  final SessionController session;
  final VoidCallback onSignIn;
  final ValueChanged<LeaveGuard?>? registerLeaveGuard;
  @override
  State<PostDetailsView> createState() => _PostDetailsViewState();
}

class _PostDetailsViewState extends State<PostDetailsView> {
  late final model = PostDetailsViewModel(
    widget.postId,
    widget.repository,
    areas: widget.areas,
  );
  late final comments = PostCommentsViewModel(
    widget.postId,
    widget.repository,
    widget.session,
    postAvailable: () => model.post != null && !model.busy && !unavailable,
  );
  final draft = TextEditingController();
  final _detailScroll = ScrollController();
  Future<bool>? _confirmation;
  int? _draftOwner;
  int _draftGeneration = -1;
  bool get unavailable =>
      model.error?.statusCode == 404 ||
      comments.error?.statusCode == 404 ||
      comments.pageError?.statusCode == 404;
  @override
  void initState() {
    super.initState();
    _draftOwner = widget.session.restoring ? null : widget.session.user?.id;
    _draftGeneration = widget.session.generation;
    widget.session.addListener(sessionChanged);
    widget.registerLeaveGuard?.call(leaveForTab);
    refresh();
  }

  @override
  void dispose() {
    widget.registerLeaveGuard?.call(null);
    widget.session.removeListener(sessionChanged);
    draft.dispose();
    _detailScroll.dispose();
    comments.dispose();
    model.dispose();
    super.dispose();
  }

  void sessionChanged() {
    final owner = widget.session.restoring ? null : widget.session.user?.id;
    if (owner != _draftOwner || widget.session.generation != _draftGeneration) {
      _draftOwner = owner;
      _draftGeneration = widget.session.generation;
      if (mounted) setState(draft.clear);
    }
  }

  Future<void> refresh() => Future.wait([model.refresh(), comments.refresh()]);
  Future<bool> confirmLeave() async {
    if (comments.sending) return false;
    if (draft.text.trim().isEmpty) return true;
    if (_confirmation != null) return _confirmation!;
    _confirmation = showDialog<bool>(
      context: context,
      useRootNavigator: isFloodMobile,
      builder: (context) => AlertDialog(
        title: const Text('Bỏ nội dung bình luận?'),
        content: Text(
          comments.uncertain
              ? 'Lần gửi trước chưa có kết quả xác nhận. Nội dung trên màn hình sẽ bị bỏ; bạn có thể kiểm tra Bình luận của tôi.'
              : 'Bình luận chưa gửi sẽ bị bỏ khi rời màn hình.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Ở lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Bỏ nội dung'),
          ),
        ],
      ),
    ).then((value) => value ?? false);
    final result = await _confirmation!;
    _confirmation = null;
    return result;
  }

  Future<bool> leaveForTab() async {
    if (!await confirmLeave()) return false;
    if (mounted) setState(draft.clear);
    return true;
  }

  Future<void> back() async {
    if (await confirmLeave() && mounted) Navigator.pop(context);
  }

  Future<void> send() async {
    final result = await comments.submit(draft.text);
    if (!mounted || result == null) return;
    setState(draft.clear);
    if (isFloodMobile && comments.ownSubmissions.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_detailScroll.hasClients) return;
        final end = _detailScroll.position.maxScrollExtent;
        if (MobileMotion.reduced(context)) {
          _detailScroll.jumpTo(end);
        } else {
          _detailScroll.animateTo(
            end,
            duration: MobileMotion.tab,
            curve: MobileMotion.ease,
          );
        }
      });
    }
  }

  void openMine() {
    final owner = widget.session.user?.id;
    if (owner == null) {
      widget.onSignIn();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MyCommentsView(
          repository: widget.repository,
          ownerId: owner,
          postId: widget.postId,
        ),
      ),
    );
  }

  Future<void> report({int? commentId}) async {
    if (widget.session.user == null) {
      widget.onSignIn();
      return;
    }
    final owner = widget.session.user!.id,
        generation = widget.session.generation;
    final dialog = kIsWeb
        ? showFluidDialog<bool>
        : isFloodMobile
        ? showMobileReport
        : showDialog<bool>;
    final sent = await dialog(
      context: context,
      useRootNavigator: isFloodMobile,
      barrierDismissible: false,
      builder: (_) => ReportPostDialog(
        postId: commentId == null ? widget.postId : null,
        commentId: commentId,
        repository: widget.repository,
        ownerIsCurrent: () =>
            widget.session.user?.id == owner &&
            widget.session.generation == generation,
      ),
    );
    if (mounted && sent == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Đã gửi báo cáo để xem xét. Nội dung không tự động bị gỡ.',
          ),
        ),
      );
    }
  }

  Widget _commentForm() => CommentForm(
    model: comments,
    controller: draft,
    signedIn: widget.session.user != null,
    restoring: widget.session.restoring,
    onSignIn: widget.onSignIn,
    onSubmit: send,
    onMine: openMine,
    onChanged: (_) => setState(() {}),
  );

  Widget _detailBody(Widget content, {required bool showComposer}) {
    if (!isFloodMobile || !showComposer) return content;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: content),
        Material(
          color: Colors.white,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Divider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    MobileSpec.margin,
                    8,
                    MobileSpec.margin,
                    6,
                  ),
                  child: _commentForm(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([model, comments, widget.session]),
    builder: (context, _) {
      final post = model.post;
      return PopScope(
        canPop: draft.text.trim().isEmpty && !comments.sending,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) back();
        },
        child: Scaffold(
          appBar: AppBar(
            leading: BackButton(onPressed: back),
            title: const Text('Bài viết'),
            actions: [
              if (post != null && !unavailable)
                PopupMenuButton<String>(
                  useRootNavigator: isFloodMobile,
                  tooltip: 'Tùy chọn bài viết',
                  icon: const Icon(AppIcons.moreVert),
                  onSelected: (_) => report(),
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'report',
                      child: Text('Báo cáo bài viết'),
                    ),
                  ],
                ),
            ],
          ),
          body: _detailBody(
            AppContentWidth(
              child: RefreshIndicator(
                onRefresh: refresh,
                child: CustomScrollView(
                  controller: _detailScroll,
                  key: ValueKey('post-detail-scroll-${widget.postId}'),
                  keyboardDismissBehavior: isFloodMobile
                      ? ScrollViewKeyboardDismissBehavior.onDrag
                      : ScrollViewKeyboardDismissBehavior.manual,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (model.busy) ...[
                              const LinearProgressIndicator(),
                              const SizedBox(height: 12),
                              const SkeletonBlock(height: 240),
                            ],
                            if (unavailable)
                              DataState(
                                title: 'Bài viết không còn khả dụng',
                                message:
                                    'Bài có thể đã được gỡ hoặc không còn công khai.',
                                action: refresh,
                              )
                            else if (model.error != null)
                              DataState(
                                title: 'Chưa tải được bài viết',
                                message: model.error!.message,
                                action: refresh,
                              ),
                            if (post != null && !unavailable)
                              PostDetailContent(
                                post: post,
                                repository: widget.repository,
                                areaName: model.areaLoading
                                    ? 'Đang tải tên khu vực…'
                                    : model.areaName,
                                onAreaRetry: model.areaError == null
                                    ? null
                                    : model.loadArea,
                                onPhoto: (media) =>
                                    Navigator.of(
                                      context,
                                      rootNavigator: isFloodMobile,
                                    ).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => PostImageView(
                                          postId: post.id,
                                          mediaId: media.id,
                                          repository: widget.repository,
                                        ),
                                      ),
                                    ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (post != null && !unavailable) ...[
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Bình luận',
                                style: AppTypography.heading,
                              ),
                              if (!isFloodMobile) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'Đã tải ${comments.comments.length} bình luận công khai',
                                  style: AppTypography.secondary,
                                ),
                              ],
                              if (comments.loading)
                                const Padding(
                                  padding: EdgeInsets.only(top: 12),
                                  child: LinearProgressIndicator(),
                                ),
                              if (comments.error != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: InlineNotice(
                                    message:
                                        'Chưa cập nhật được bình luận. ${comments.error!.message}',
                                    action: comments.loading
                                        ? null
                                        : comments.refresh,
                                  ),
                                ),
                              if (comments.comments.isEmpty &&
                                  !comments.loading &&
                                  comments.error == null)
                                if (isFloodMobile)
                                  const Card(
                                    margin: EdgeInsets.only(top: 10),
                                    elevation: 0,
                                    color: MobileColors.surface,
                                    child: Padding(
                                      padding: EdgeInsets.all(14),
                                      child: Center(
                                        child: Text('Chưa có bình luận'),
                                      ),
                                    ),
                                  )
                                else
                                  const Padding(
                                    padding: EdgeInsets.only(top: 12),
                                    child: Text(
                                      'Chưa có bình luận công khai.',
                                      style: AppTypography.body,
                                    ),
                                  ),
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverList.separated(
                          itemCount: comments.comments.length,
                          separatorBuilder: (_, i) => const SizedBox(height: 8),
                          itemBuilder: (context, i) {
                            final item = comments.comments[i];
                            final tile = CommentTile(
                              comment: item,
                              onReport: () => report(commentId: item.id),
                            );
                            if (isFloodMobile) {
                              return Column(
                                key: ValueKey('public-comment-${item.id}'),
                                children: [const Divider(), tile],
                              );
                            }
                            return AppSurface(
                              key: ValueKey('public-comment-${item.id}'),
                              padding: EdgeInsets.zero,
                              child: tile,
                            );
                          },
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (comments.loadingMore)
                                const Center(
                                  child: CircularProgressIndicator(),
                                ),
                              if (comments.pageError != null)
                                InlineNotice(
                                  message:
                                      'Chưa tải được trang bình luận tiếp theo. ${comments.pageError!.message}',
                                  action: comments.loadingMore
                                      ? null
                                      : comments.next,
                                )
                              else if (comments.hasNextPage)
                                OutlinedButton(
                                  onPressed:
                                      comments.loading || comments.loadingMore
                                      ? null
                                      : comments.next,
                                  child: const Text('Tải thêm bình luận'),
                                ),
                              if (comments.ownSubmissions.isNotEmpty) ...[
                                const SizedBox(height: 16),
                                const Text(
                                  'Bình luận vừa gửi của bạn',
                                  style: AppTypography.title,
                                ),
                                for (final item in comments.ownSubmissions)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: AppSurface(
                                      key: ValueKey('own-comment-${item.id}'),
                                      padding: EdgeInsets.zero,
                                      child: CommentTile(
                                        comment: item,
                                        own: true,
                                        onReport: item.status == 'APPROVED'
                                            ? () => report(commentId: item.id)
                                            : null,
                                      ),
                                    ),
                                  ),
                              ],
                              if (comments.ownError != null)
                                InlineNotice(
                                  message:
                                      'Chưa cập nhật được trạng thái bình luận của bạn.',
                                  action: comments.refreshOwn,
                                ),
                              const SizedBox(height: 16),
                              if (!isFloodMobile) _commentForm(),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SliverBottomInset(),
                  ],
                ),
              ),
            ),
            showComposer: post != null && !unavailable,
          ),
        ),
      );
    },
  );
}
