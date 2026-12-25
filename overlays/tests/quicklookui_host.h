// Copyright (C) 2026 Lubos Dolezel
//
// The Darling-only DarlingHost category of QLPreviewReply, as src/frameworks/Quartz/QuickLookUI/src/QLPreviewReplyHost.h
// of the darling repository declares it (not in the installed header). quicklookui.swift imports it with
// -import-objc-header, to run the blocks that the Swift initializers store. Keep it equal to that header.
#import <QuickLookUI/QuickLookUI.h>

typedef NS_ENUM(NSInteger, QLPreviewReplyKind) {
    QLPreviewReplyKindDrawing,
    QLPreviewReplyKindFile,
    QLPreviewReplyKindData,
    QLPreviewReplyKindPDF,
};

NS_ASSUME_NONNULL_BEGIN

@interface QLPreviewReply (DarlingHost)
@property (readonly) QLPreviewReplyKind kind;
@property (readonly) CGSize contentSize;
@property (readonly) BOOL isBitmap;
@property (readonly, nullable) NSURL *fileURL;
@property (readonly, nullable) UTType *contentType;
- (BOOL)drawIntoContext:(CGContextRef)context error:(NSError **)error;
- (nullable NSData *)createDataAndReturnError:(NSError **)error;
- (nullable PDFDocument *)createDocumentAndReturnError:(NSError **)error;
@end

NS_ASSUME_NONNULL_END
