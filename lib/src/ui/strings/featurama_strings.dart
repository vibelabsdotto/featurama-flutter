import 'dart:ui' show Locale;

import 'de.dart';
import 'es.dart';
import 'fr.dart';
import 'it.dart';
import 'ja.dart';
import 'ko.dart';
import 'nl.dart';
import 'pl.dart';
import 'pt.dart';
import 'zh.dart';

/// Texts of the feedback screen and the support chat.
///
/// The screens use the device language when no strings are passed. Use
/// [FeaturamaStrings.forLocale] to select a language and [copyWith] to change
/// single texts. The default constructor uses English for everything you omit.
class FeaturamaStrings {
  /// Creates English strings with optional replacements.
  const FeaturamaStrings({
    this.locale = 'en',
    this.title = 'Feature Requests',
    this.filterNew = 'New',
    this.filterPlanned = 'Planned',
    this.filterInProgress = 'In Progress',
    this.filterDone = 'Done',
    this.titlePlaceholder = 'Feature title',
    this.descriptionPlaceholder = 'Describe the feature...',
    this.submit = 'Submit',
    this.cancel = 'Cancel',
    this.empty = 'No feature requests yet',
    this.emptyHint = 'Be the first to suggest a feature!',
    this.error = 'Something went wrong',
    this.retry = 'Retry',
    this.badgePlanned = 'Planned',
    this.badgePending = 'Pending approval',
    this.addRequest = 'Add feature request',
    this.close = 'Close',
    this.refresh = 'Refresh',
    this.loadMore = 'Load more',
    this.loading = 'Loading...',
    this.submitError = 'Could not submit your request. Please try again.',
    this.voteError = 'Could not update your vote. Please try again.',
    this.configError = 'Could not load submission settings. Please retry.',
    this.requiredFields = 'Title and description are required.',
    this.emailOptional = 'Email (optional)',
    this.emailRequired = 'Email (required)',
    this.invalidEmail = 'Enter a valid email address.',
    this.vote = 'Vote',
    this.removeVote = 'Remove vote',
    this.viewDetails = 'View details',
    this.comments = 'Comments',
    this.back = 'Back',
    this.editRequest = 'Edit request',
    this.saveChanges = 'Save changes',
    this.editError =
        'Could not save your changes. Your draft is kept. Please retry.',
    this.commentPlaceholder = 'Write a comment...',
    this.addComment = 'Add comment',
    this.commentRequired = 'Write a comment before sending.',
    this.commentTooLong = 'Comments must be 2000 characters or fewer.',
    this.requestTooLong = 'Use at most 200 characters for the title and 5000 for the description.',
    this.commentError = 'Could not send your comment. Your draft is kept. Refresh before retrying if the connection was interrupted.',
    this.commentsError = 'Could not load comments. Please retry.',
    this.noComments = 'No comments yet.',
    this.toggleCommentVote = 'Toggle comment vote',
    this.pendingDiscussion = 'Only the submitter can comment while approval is pending. Voting is available after approval.',
    this.anonymousAuthor = 'App user',
    this.teamAuthor = 'Team',
    this.authError = 'Authentication failed. Check that the project key and API origin belong to the same backend. Current hosting uses https://newapi.featurama.app. Legacy keys need their explicit legacy origin.',
    this.commentSent = 'Comment added.',
    this.badgeDeclined = 'Declined',
    this.shippedTitleOwn = 'Your idea is live',
    this.shippedTitleVoted = 'An idea you voted for is live',
    this.shippedBody = '"{title}" is now in the app.',
    this.rateApp = 'Rate the app',
    this.rateOpenError = 'Couldn\'t open the store.',
    this.youAuthor = 'You',
    this.supportEntry = 'Ask a question or report a problem',
    this.supportTitle = 'Support',
    this.supportEmpty = 'How can we help?',
    this.supportEmptyHint =
        'Ask a question or report a problem. The answer appears right here.',
    this.supportUnavailable = 'The support chat is not available right now.',
    this.messagePlaceholder = 'Write a message...',
    this.sendMessage = 'Send message',
    this.messageSending = 'Sending...',
    this.messageFailed = 'Not sent. Tap to retry.',
    this.messageTooLong = 'Messages can have up to 5000 characters.',
    this.offline =
        'No connection. New messages appear as soon as you are back online.',
    this.unreadMessages = 'Unread messages: {count}',
    this.today = 'Today',
    this.yesterday = 'Yesterday',
    this.addImage = 'Add image',
    this.removeImage = 'Remove image',
    this.openImage = 'Open image',
    this.imageLoadError = 'Could not load the image.',
    this.imageAddError = 'Could not add the image.',
    this.imageTooLarge = 'The image is too large.',
  });

  /// The bundled strings for [locale].
  ///
  /// Supports English, German, French, Spanish, Portuguese, Italian, Dutch,
  /// Polish, Japanese, Korean and Chinese. Other languages use English.
  factory FeaturamaStrings.forLocale(Locale locale) =>
      switch (locale.languageCode) {
        'de' => germanStrings,
        'es' => spanishStrings,
        'fr' => frenchStrings,
        'it' => italianStrings,
        'ja' => japaneseStrings,
        'ko' => koreanStrings,
        'nl' => dutchStrings,
        'pl' => polishStrings,
        'pt' => portugueseStrings,
        'zh' => chineseStrings,
        _ => const FeaturamaStrings(),
      };

  /// Language code used to format dates and times.
  final String locale;

  /// English: Feature Requests
  final String title;

  /// English: New
  final String filterNew;

  /// English: Planned
  final String filterPlanned;

  /// English: In Progress
  final String filterInProgress;

  /// English: Done
  final String filterDone;

  /// English: Feature title
  final String titlePlaceholder;

  /// English: Describe the feature...
  final String descriptionPlaceholder;

  /// English: Submit
  final String submit;

  /// English: Cancel
  final String cancel;

  /// English: No feature requests yet
  final String empty;

  /// English: Be the first to suggest a feature!
  final String emptyHint;

  /// English: Something went wrong
  final String error;

  /// English: Retry
  final String retry;

  /// English: Planned
  final String badgePlanned;

  /// English: Pending approval
  final String badgePending;

  /// English: Add feature request
  final String addRequest;

  /// English: Close
  final String close;

  /// English: Refresh
  final String refresh;

  /// English: Load more
  final String loadMore;

  /// English: Loading...
  final String loading;

  /// English: Could not submit your request. Please try again.
  final String submitError;

  /// English: Could not update your vote. Please try again.
  final String voteError;

  /// English: Could not load submission settings. Please retry.
  final String configError;

  /// English: Title and description are required.
  final String requiredFields;

  /// English: Email (optional)
  final String emailOptional;

  /// English: Email (required)
  final String emailRequired;

  /// English: Enter a valid email address.
  final String invalidEmail;

  /// English: Vote
  final String vote;

  /// English: Remove vote
  final String removeVote;

  /// English: View details
  final String viewDetails;

  /// English: Comments
  final String comments;

  /// English: Back
  final String back;

  /// English: Edit request
  final String editRequest;

  /// English: Save changes
  final String saveChanges;

  /// English: Could not save your changes. Your draft is kept. Please ...
  final String editError;

  /// English: Write a comment...
  final String commentPlaceholder;

  /// English: Add comment
  final String addComment;

  /// English: Write a comment before sending.
  final String commentRequired;

  /// English: Comments must be 2000 characters or fewer.
  final String commentTooLong;

  /// English: Use at most 200 characters for the title and 5000 for ...
  final String requestTooLong;

  /// English: Could not send your comment. Your draft is kept. Refresh ...
  final String commentError;

  /// English: Could not load comments. Please retry.
  final String commentsError;

  /// English: No comments yet.
  final String noComments;

  /// English: Toggle comment vote
  final String toggleCommentVote;

  /// English: Only the submitter can comment while approval is ...
  final String pendingDiscussion;

  /// English: App user
  final String anonymousAuthor;

  /// English: Team
  final String teamAuthor;

  /// English: Authentication failed. Check that the project key and ...
  final String authError;

  /// English: Comment added.
  final String commentSent;

  /// English: Declined
  final String badgeDeclined;

  /// English: Your idea is live
  final String shippedTitleOwn;

  /// English: An idea you voted for is live
  final String shippedTitleVoted;

  /// English: "{title}" is now in the app..
  ///
  /// `{title}` is replaced with the request title.
  final String shippedBody;

  /// English: Rate the app
  final String rateApp;

  /// English: Couldn't open the store.
  final String rateOpenError;

  /// English: You
  final String youAuthor;

  /// English: Ask a question or report a problem
  final String supportEntry;

  /// English: Support
  final String supportTitle;

  /// English: How can we help?
  final String supportEmpty;

  /// English: Ask a question or report a problem. The answer appears ...
  final String supportEmptyHint;

  /// English: The support chat is not available right now.
  final String supportUnavailable;

  /// English: Write a message...
  final String messagePlaceholder;

  /// English: Send message
  final String sendMessage;

  /// English: Sending...
  final String messageSending;

  /// English: Not sent. Tap to retry.
  final String messageFailed;

  /// English: Messages can have up to 5000 characters.
  final String messageTooLong;

  /// English: No connection. New messages appear as soon as you are ...
  final String offline;

  /// English: Unread messages: {count}.
  ///
  /// `{count}` is replaced with the number of messages.
  final String unreadMessages;

  /// English: Today
  final String today;

  /// English: Yesterday
  final String yesterday;

  /// English: Add image
  final String addImage;

  /// English: Remove image
  final String removeImage;

  /// English: Open image
  final String openImage;

  /// English: Could not load the image.
  final String imageLoadError;

  /// English: Could not add the image.
  final String imageAddError;

  /// English: The image is too large.
  final String imageTooLarge;

  /// Returns a copy with the given texts replaced.
  FeaturamaStrings copyWith({
    String? locale,
    String? title,
    String? filterNew,
    String? filterPlanned,
    String? filterInProgress,
    String? filterDone,
    String? titlePlaceholder,
    String? descriptionPlaceholder,
    String? submit,
    String? cancel,
    String? empty,
    String? emptyHint,
    String? error,
    String? retry,
    String? badgePlanned,
    String? badgePending,
    String? addRequest,
    String? close,
    String? refresh,
    String? loadMore,
    String? loading,
    String? submitError,
    String? voteError,
    String? configError,
    String? requiredFields,
    String? emailOptional,
    String? emailRequired,
    String? invalidEmail,
    String? vote,
    String? removeVote,
    String? viewDetails,
    String? comments,
    String? back,
    String? editRequest,
    String? saveChanges,
    String? editError,
    String? commentPlaceholder,
    String? addComment,
    String? commentRequired,
    String? commentTooLong,
    String? requestTooLong,
    String? commentError,
    String? commentsError,
    String? noComments,
    String? toggleCommentVote,
    String? pendingDiscussion,
    String? anonymousAuthor,
    String? teamAuthor,
    String? authError,
    String? commentSent,
    String? badgeDeclined,
    String? shippedTitleOwn,
    String? shippedTitleVoted,
    String? shippedBody,
    String? rateApp,
    String? rateOpenError,
    String? youAuthor,
    String? supportEntry,
    String? supportTitle,
    String? supportEmpty,
    String? supportEmptyHint,
    String? supportUnavailable,
    String? messagePlaceholder,
    String? sendMessage,
    String? messageSending,
    String? messageFailed,
    String? messageTooLong,
    String? offline,
    String? unreadMessages,
    String? today,
    String? yesterday,
    String? addImage,
    String? removeImage,
    String? openImage,
    String? imageLoadError,
    String? imageAddError,
    String? imageTooLarge,
  }) => FeaturamaStrings(
    locale: locale ?? this.locale,
    title: title ?? this.title,
    filterNew: filterNew ?? this.filterNew,
    filterPlanned: filterPlanned ?? this.filterPlanned,
    filterInProgress: filterInProgress ?? this.filterInProgress,
    filterDone: filterDone ?? this.filterDone,
    titlePlaceholder: titlePlaceholder ?? this.titlePlaceholder,
    descriptionPlaceholder:
        descriptionPlaceholder ?? this.descriptionPlaceholder,
    submit: submit ?? this.submit,
    cancel: cancel ?? this.cancel,
    empty: empty ?? this.empty,
    emptyHint: emptyHint ?? this.emptyHint,
    error: error ?? this.error,
    retry: retry ?? this.retry,
    badgePlanned: badgePlanned ?? this.badgePlanned,
    badgePending: badgePending ?? this.badgePending,
    addRequest: addRequest ?? this.addRequest,
    close: close ?? this.close,
    refresh: refresh ?? this.refresh,
    loadMore: loadMore ?? this.loadMore,
    loading: loading ?? this.loading,
    submitError: submitError ?? this.submitError,
    voteError: voteError ?? this.voteError,
    configError: configError ?? this.configError,
    requiredFields: requiredFields ?? this.requiredFields,
    emailOptional: emailOptional ?? this.emailOptional,
    emailRequired: emailRequired ?? this.emailRequired,
    invalidEmail: invalidEmail ?? this.invalidEmail,
    vote: vote ?? this.vote,
    removeVote: removeVote ?? this.removeVote,
    viewDetails: viewDetails ?? this.viewDetails,
    comments: comments ?? this.comments,
    back: back ?? this.back,
    editRequest: editRequest ?? this.editRequest,
    saveChanges: saveChanges ?? this.saveChanges,
    editError: editError ?? this.editError,
    commentPlaceholder: commentPlaceholder ?? this.commentPlaceholder,
    addComment: addComment ?? this.addComment,
    commentRequired: commentRequired ?? this.commentRequired,
    commentTooLong: commentTooLong ?? this.commentTooLong,
    requestTooLong: requestTooLong ?? this.requestTooLong,
    commentError: commentError ?? this.commentError,
    commentsError: commentsError ?? this.commentsError,
    noComments: noComments ?? this.noComments,
    toggleCommentVote: toggleCommentVote ?? this.toggleCommentVote,
    pendingDiscussion: pendingDiscussion ?? this.pendingDiscussion,
    anonymousAuthor: anonymousAuthor ?? this.anonymousAuthor,
    teamAuthor: teamAuthor ?? this.teamAuthor,
    authError: authError ?? this.authError,
    commentSent: commentSent ?? this.commentSent,
    badgeDeclined: badgeDeclined ?? this.badgeDeclined,
    shippedTitleOwn: shippedTitleOwn ?? this.shippedTitleOwn,
    shippedTitleVoted: shippedTitleVoted ?? this.shippedTitleVoted,
    shippedBody: shippedBody ?? this.shippedBody,
    rateApp: rateApp ?? this.rateApp,
    rateOpenError: rateOpenError ?? this.rateOpenError,
    youAuthor: youAuthor ?? this.youAuthor,
    supportEntry: supportEntry ?? this.supportEntry,
    supportTitle: supportTitle ?? this.supportTitle,
    supportEmpty: supportEmpty ?? this.supportEmpty,
    supportEmptyHint: supportEmptyHint ?? this.supportEmptyHint,
    supportUnavailable: supportUnavailable ?? this.supportUnavailable,
    messagePlaceholder: messagePlaceholder ?? this.messagePlaceholder,
    sendMessage: sendMessage ?? this.sendMessage,
    messageSending: messageSending ?? this.messageSending,
    messageFailed: messageFailed ?? this.messageFailed,
    messageTooLong: messageTooLong ?? this.messageTooLong,
    offline: offline ?? this.offline,
    unreadMessages: unreadMessages ?? this.unreadMessages,
    today: today ?? this.today,
    yesterday: yesterday ?? this.yesterday,
    addImage: addImage ?? this.addImage,
    removeImage: removeImage ?? this.removeImage,
    openImage: openImage ?? this.openImage,
    imageLoadError: imageLoadError ?? this.imageLoadError,
    imageAddError: imageAddError ?? this.imageAddError,
    imageTooLarge: imageTooLarge ?? this.imageTooLarge,
  );
}
