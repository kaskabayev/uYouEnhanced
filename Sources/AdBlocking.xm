
#import "uYouPlus.h"
#import "UYTLog.h"

%group uYouAdBlockingWorkaroundLite
%hook YTGlobalConfig
- (BOOL)shouldBlockUpgradeDialog { return YES; }
%end
%hook YTIPlayerResponse
%new(@@:)
- (NSMutableArray *)playerAdsArray {
    return [NSMutableArray array];
}
%new(@@:)
- (NSMutableArray *)adSlotsArray {
    return [NSMutableArray array];
}
%end
%hook YTIClientMdxGlobalConfig
%new(B@:)
- (BOOL)enableSkippableAd { return YES; }
%end
%hook YTHotConfig
- (BOOL)clientInfraClientConfigIosEnableFillingEncodedHacksInnertubeContext { return NO; }
%end
%hook YTAdShieldUtils
+ (id)spamSignalsDictionary { return @{}; }
+ (id)spamSignalsDictionaryWithoutIDFA { return @{}; }
%end
%hook YTDataUtils
+ (id)spamSignalsDictionary { return @{ @"ms": @"" }; }
+ (id)spamSignalsDictionaryWithoutIDFA { return @{}; }
%end
%hook YTLocalPlaybackController
- (id)createAdsPlaybackCoordinator { return nil; }
%end

%hook MDXSession
- (void)adPlaying:(id)ad {}
%end
%end

%group uYouAdBlockingWorkaround
%hook YTGlobalConfig
- (BOOL)shouldBlockUpgradeDialog { return YES; }
%end
%hook YTIPlayerResponse
%new(@@:)
- (NSMutableArray *)playerAdsArray {
    return [NSMutableArray array];
}
%new(@@:)
- (NSMutableArray *)adSlotsArray {
    return [NSMutableArray array];
}
%end
%hook YTIClientMdxGlobalConfig
%new(B@:)
- (BOOL)enableSkippableAd { return YES; }
%end
%hook YTHotConfig
- (BOOL)clientInfraClientConfigIosEnableFillingEncodedHacksInnertubeContext { return NO; }
%end
%hook YTAdShieldUtils
+ (id)spamSignalsDictionary { return @{}; }
+ (id)spamSignalsDictionaryWithoutIDFA { return @{}; }
%end
%hook YTDataUtils
+ (id)spamSignalsDictionary { return @{ @"ms": @"" }; }
+ (id)spamSignalsDictionaryWithoutIDFA { return @{}; }
%end
%hook YTLocalPlaybackController
- (id)createAdsPlaybackCoordinator { return nil; }
%end
%hook MDXSession
- (void)adPlaying:(id)ad {}
%end
%hook MDXSessionImpl
- (void)adPlaying:(id)ad {}
%end
static BOOL isAdsReelContentModel(YTReelContentModel *model) {
    if ([model respondsToSelector:@selector(videoType)])
        return ((YTReelModel *)model).videoType == 3;
    if ([model isKindOfClass:%c(YTReelNonVideoContentModel)])
        return [[[(YTReelNonVideoContentModel *)model renderer].customData description] containsString:@"YTIReelNonVideoAdsCustomData_reelNonVideoAdsCustomData"];
    return NO;
}
%hook YTReelDataSource
- (YTReelContentModel *)makeContentModelForEntry:(id)entry {
    YTReelContentModel *model = %orig;
    if (isAdsReelContentModel(model))
        return nil;
    return model;
}
%end
%hook YTReelContentModel
+ (YTReelContentModel *)makeContentModelForEntry:(id)entry {
    YTReelContentModel *model = %orig;
    if (isAdsReelContentModel(model))
        return nil;
    return model;
}
%end
%hook YTReelInfinitePlaybackDataSource
- (YTReelContentModel *)makeContentModelForEntry:(id)entry {
    YTReelContentModel *model = %orig;
    if (isAdsReelContentModel(model))
        return nil;
    return model;
}
- (void)setReels:(NSMutableOrderedSet <YTReelContentModel *> *)reels {
    [reels removeObjectsAtIndexes:[reels indexesOfObjectsPassingTest:^BOOL(YTReelContentModel *obj, NSUInteger idx, BOOL *stop) {
        return isAdsReelContentModel(obj);
    }]];
    %orig;
}
%end
static BOOL isProductList(YTICommand *command) {
    if ([command respondsToSelector:@selector(yt_showEngagementPanelEndpoint)]) {
        YTIShowEngagementPanelEndpoint *endpoint = [command yt_showEngagementPanelEndpoint];
        return [endpoint.identifier.tag isEqualToString:@"PAproduct_list"];
    }
    return NO;
}
%hook YTWatchNextResponseViewController
- (void)loadWithModel:(YTIWatchNextResponse *)model {
    YTICommand *onUiReady = model.onUiReady;
    if ([onUiReady respondsToSelector:@selector(yt_commandExecutorCommand)]) {
        YTICommandExecutorCommand *commandExecutorCommand = [onUiReady yt_commandExecutorCommand];
        NSMutableArray <YTICommand *> *commandsArray = commandExecutorCommand.commandsArray;
        [commandsArray removeObjectsAtIndexes:[commandsArray indexesOfObjectsPassingTest:^BOOL(YTICommand *command, NSUInteger idx, BOOL *stop) {
            return isProductList(command);
        }]];
    }
    if (isProductList(onUiReady))
        model.onUiReady = nil;
    %orig;
}
%end
%hook YTMainAppVideoPlayerOverlayViewController

- (void)playerOverlayProvider:(YTPlayerOverlayProvider *)provider didInsertPlayerOverlay:(YTPlayerOverlay *)overlay {
    if ([[overlay overlayIdentifier] isEqualToString:@"player_overlay_product_in_video"]) return;
    %orig;
}
%end
NSString *getAdString(NSString *description) {
    for (NSString *str in @[
        @"brand_promo",
        @"brand_video_shelf",
        @"carousel_footered_layout",
        @"carousel_headered_layout",
        @"eml.expandable_metadata",
        @"feed_ad_metadata",
        @"full_width_portrait_image_layout",
        @"full_width_square_image_layout",
        @"grid_ads_image_layout",
        @"landscape_image_wide_button_layout",
        @"post_shelf",
        @"product_carousel",
        @"product_engagement_panel",
        @"product_item",
        @"shopping_carousel",
        @"shopping_item_card_list",
        @"statement_banner",
        @"square_image_layout",
        @"text_image_button_layout",
        @"text_search_ad",
        @"video_display_full_layout",
        @"video_display_full_buttoned_layout"
    ])
        if ([description containsString:str]) return str;
    return nil;
}
UYTFeedFlags UYTFeedFlagsFor(id r) {
    static const void *kFlagsKey = &kFlagsKey;
    if (!r) return 0;
    NSNumber *cached = objc_getAssociatedObject(r, kFlagsKey);
    if (cached) return cached.unsignedIntegerValue;
    UYTFeedFlags f = 0;
    if ([r respondsToSelector:@selector(hasCompatibilityOptions)] && [(YTIElementRenderer *)r hasCompatibilityOptions] && [(YTIElementRenderer *)r compatibilityOptions].hasAdLoggingData)
        f |= UYTFeedAd;
    // -description text-serializes the whole protobuf: do it once per renderer, never per scroll pass.
    NSString *d = [r description];
    if (!(f & UYTFeedAd) && getAdString(d)) f |= UYTFeedAd;
    if ([d containsString:@"shorts_shelf"] || [d containsString:@"shorts_video_cell"]) f |= UYTFeedShorts;
    if (f & UYTFeedAd) UYTDebugInfo(@"YTX ad renderer=%@", NSStringFromClass([r class]));
    objc_setAssociatedObject(r, kFlagsKey, @(f), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return f;
}
static BOOL isAdRenderer(YTIElementRenderer *elementRenderer, int kind) {
    return (UYTFeedFlagsFor(elementRenderer) & UYTFeedAd) != 0;
}
static const void *kAdCleanKey = &kAdCleanKey;

static BOOL isAdSection(YTIItemSectionRenderer *sectionRenderer) {
    if (objc_getAssociatedObject(sectionRenderer, kAdCleanKey)) return NO;

    static Class shelfClass, itemSectionClass;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        shelfClass = %c(YTIShelfRenderer);
        itemSectionClass = %c(YTIItemSectionRenderer);
    });

    if ([sectionRenderer isKindOfClass:shelfClass]) {
        YTIShelfSupportedRenderers *content = ((YTIShelfRenderer *)sectionRenderer).content;
        YTIHorizontalListRenderer *horizontalListRenderer = content.horizontalListRenderer;
        NSMutableArray <YTIHorizontalListSupportedRenderers *> *itemsArray = horizontalListRenderer.itemsArray;
        NSIndexSet *removeItemsArrayIndexes = [itemsArray indexesOfObjectsPassingTest:^BOOL(YTIHorizontalListSupportedRenderers *horizontalListSupportedRenderers, NSUInteger idx2, BOOL *stop2) {
            YTIElementRenderer *elementRenderer = horizontalListSupportedRenderers.elementRenderer;
            return isAdRenderer(elementRenderer, 4);
        }];
        if (removeItemsArrayIndexes.count) {
            [itemsArray removeObjectsAtIndexes:removeItemsArrayIndexes];
        }
        // Lazy shelf: items not loaded yet, re-check on the next pass.
        if (itemsArray.count == 0) return NO;
    }

    if (![sectionRenderer isKindOfClass:itemSectionClass]) {
        objc_setAssociatedObject(sectionRenderer, kAdCleanKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return NO;
    }

    NSMutableArray <YTIItemSectionSupportedRenderers *> *contentsArray = sectionRenderer.contentsArray;
    if (contentsArray.count > 1) {
        NSIndexSet *removeContentsArrayIndexes = [contentsArray indexesOfObjectsPassingTest:^BOOL(YTIItemSectionSupportedRenderers *sectionSupportedRenderers, NSUInteger idx2, BOOL *stop2) {
            YTIElementRenderer *elementRenderer = sectionSupportedRenderers.elementRenderer;
            return isAdRenderer(elementRenderer, 3);
        }];
        if (removeContentsArrayIndexes.count) {
            [contentsArray removeObjectsAtIndexes:removeContentsArrayIndexes];
        }
    }
    if (contentsArray.count == 0) {
        return NO;
    }
    YTIItemSectionSupportedRenderers *firstObject = [contentsArray firstObject];
    YTIElementRenderer *elementRenderer = firstObject.elementRenderer;
    BOOL isAd = isAdRenderer(elementRenderer, 2);
    if (!isAd) {
        objc_setAssociatedObject(sectionRenderer, kAdCleanKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return isAd;
}

static NSIndexSet *adIndexes(NSArray *array) {
    return [array indexesOfObjectsPassingTest:^BOOL(id s, NSUInteger i, BOOL *stop) {
        return isAdSection(s);
    }];
}

static BOOL isAdSectionEntry(id entry) {
    if ([entry isKindOfClass:%c(YTIItemSectionSupportedRenderers)])
        return isAdRenderer(((YTIItemSectionSupportedRenderers *)entry).elementRenderer, 5);
    if ([entry isKindOfClass:%c(YTIElementRenderer)])
        return isAdRenderer(entry, 5);
    return NO;
}

static NSArray *filteredSectionEntries(NSArray *entries) {
    NSIndexSet *adIndexes = [entries indexesOfObjectsPassingTest:^BOOL(id entry, NSUInteger index, BOOL *stop) {
        return isAdSectionEntry(entry);
    }];
    if (!adIndexes.count) return entries;
    NSMutableArray *filteredEntries = [entries mutableCopy];
    [filteredEntries removeObjectsAtIndexes:adIndexes];
    return filteredEntries;
}

%hook _ASDisplayView
- (void)didMoveToWindow {
    %orig;
    if (!self.window) return;
    if (([self.accessibilityIdentifier isEqualToString:@"eml.expandable_metadata.vpp"]))
        [self removeFromSuperview];
}
%end
%hook YTInnerTubeCollectionViewController
- (void)displaySectionsWithReloadingSectionControllerByRenderer:(id)renderer {
    NSArray *sectionRenderers = [self valueForKey:@"_sectionRenderers"];
    if (sectionRenderers && [sectionRenderers isKindOfClass:[NSArray class]]) {
        NSIndexSet *remove = adIndexes(sectionRenderers);
        if (remove.count) {
            NSMutableArray *filtered = [sectionRenderers mutableCopy];
            [filtered removeObjectsAtIndexes:remove];
            [self setValue:filtered forKey:@"_sectionRenderers"];
        }
    }
    %orig;
}

- (void)addSectionsFromArray:(NSArray <YTIItemSectionRenderer *> *)array {
    if (array.count) {
        CFTimeInterval t0 = CACurrentMediaTime();
        NSIndexSet *remove = adIndexes(array);
        UYTDebugInfo(@"FEED ad filter n=%lu main=%d %.1fms", (unsigned long)array.count, NSThread.isMainThread, (CACurrentMediaTime() - t0) * 1e3);
        if (remove.count) {
            NSMutableArray *filtered = [array mutableCopy];
            [filtered removeObjectsAtIndexes:remove];
            %orig(filtered);
            return;
        }
    }
    %orig;
}
%end
%end

// Upstream (YouTube-X) mutation-time feed filters. Separate group so they can be
// switched off: dropping entries mid-update is the prime suspect for feed reloads.
%group uYouAdEntryFilter
%hook YTArraySectionViewModel

- (id)initWithEntries:(NSArray *)entries {
    return %orig(filteredSectionEntries(entries));
}

- (id)initWithTransform:(id)transform entries:(NSArray *)entries {
    return %orig(transform, filteredSectionEntries(entries));
}

- (void)insertEntries:(NSArray *)entries atIndex:(NSUInteger)index {
    NSArray *filteredEntries = filteredSectionEntries(entries);
    if (filteredEntries.count != entries.count)
        UYTDebugInfo(@"FEED insertEntries %lu -> %lu at %lu", (unsigned long)entries.count, (unsigned long)filteredEntries.count, (unsigned long)index);
    if (filteredEntries.count)
        %orig(filteredEntries, index);
}

- (void)replaceEntry:(id)oldEntry withEntry:(id)newEntry {
    if (isAdSectionEntry(newEntry)) {
        UYTDebugInfo(@"FEED replaceEntry dropped");
        return;
    }
    %orig;
}
%end

// Inline feed ads are inserted through externally managed ad slots after the
// section renderers have been filtered. Reject these slots before they bind a
// YTAdVideoElementsCellController to the collection view.
%hook YTAdElementsCellExternallyManagedSlotAdapterImpl

- (BOOL)isValidSlotType:(int)type {
    return NO;
}
%end
%end

%ctor {
    // Full and Lite hook the same classes; never run both.
    if (IS_ENABLED(kAdBlockWorkaround)) {
        %init(uYouAdBlockingWorkaround);
        if (!IS_ENABLED(kFeedAdEntryFilterOff)) {
            %init(uYouAdEntryFilter);
        }
    } else if (IS_ENABLED(kAdBlockWorkaroundLite)) {
        %init(uYouAdBlockingWorkaroundLite);
    }
}

