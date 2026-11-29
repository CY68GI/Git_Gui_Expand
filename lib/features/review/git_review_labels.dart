import '../../core/localization/app_localizations.dart';
import 'git_change_badge.dart';
import 'git_diff_pane.dart';
import 'git_review_panel.dart';
import 'git_state_chain.dart';

GitReviewPanelLabels gitReviewPanelLabels(AppLocalizations l10n) {
  return GitReviewPanelLabels(
    title: l10n.tr('reviewChanges'),
    close: l10n.tr('close'),
    refresh: l10n.tr('refresh'),
    unstagedScope: l10n.tr('reviewUnstagedScope'),
    stagedScope: l10n.tr('reviewStagedScope'),
    combinedScope: l10n.tr('reviewCombinedScope'),
    changedFiles: l10n.tr('changedFiles'),
    noChanges: l10n.tr('noReviewChanges'),
    loading: l10n.tr('loading'),
    loadFailed: l10n.tr('reviewLoadFailed'),
    retry: l10n.tr('retry'),
    technicalDetails: l10n.tr('technicalDetails'),
    noChangedFileSelected: l10n.tr('selectChangedFile'),
    stateChain: _stateChainLabels(l10n),
    changeBadges: _changeBadgeLabels(l10n),
  );
}

GitDiffPaneLabels gitDiffPaneLabels(AppLocalizations l10n) {
  return GitDiffPaneLabels(
    noSelectedFile: l10n.tr('selectChangedFile'),
    loading: l10n.tr('loading'),
    loadFailed: l10n.tr('reviewLoadFailed'),
    retry: l10n.tr('retry'),
    technicalDetails: l10n.tr('technicalDetails'),
    binaryFile: l10n.tr('binaryChange'),
    tooLarge: l10n.tr('reviewDiffTooLarge'),
    headMissing: l10n.tr('reviewNoCommitForComparison'),
    unavailable: l10n.tr('reviewDiffUnavailable'),
    noTextChanges: l10n.tr('noTextualChanges'),
    previousPath: l10n.tr('previousPath'),
    lineUnit: l10n.tr('diffLineUnit'),
    addedLine: l10n.tr('addedLine'),
    deletedLine: l10n.tr('deletedLine'),
    contextLine: l10n.tr('contextLine'),
    changeBadges: _changeBadgeLabels(l10n),
  );
}

GitStateChainLabels _stateChainLabels(AppLocalizations l10n) {
  return GitStateChainLabels(
    workingTree: l10n.tr('workingTree'),
    index: l10n.tr('index'),
    localBranch: l10n.tr('localBranch'),
    remote: l10n.tr('remote'),
    noBranch: l10n.tr('noBranch'),
    noUpstream: l10n.tr('noUpstream'),
    detached: l10n.tr('detached'),
    unborn: l10n.tr('noCommittedBranchYet'),
    selectScope: l10n.tr('selectReviewScope'),
  );
}

GitChangeBadgeLabels _changeBadgeLabels(AppLocalizations l10n) {
  return GitChangeBadgeLabels(
    added: l10n.tr('changeAdded'),
    modified: l10n.tr('changeModified'),
    deleted: l10n.tr('changeDeleted'),
    renamed: l10n.tr('changeRenamed'),
    copied: l10n.tr('changeCopied'),
    conflicted: l10n.tr('changeConflicted'),
    untracked: l10n.tr('changeUntracked'),
    unknown: l10n.tr('changeUnknown'),
  );
}
