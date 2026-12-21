//
// Copyright (c) 2025 Emarsys. All rights reserved.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Base URL served by EMSEchoURLProtocol. The `.test` TLD is reserved (RFC 6761)
/// and never resolves, so a request that bypasses the stub fails fast instead of
/// hitting the network.
extern NSString *const EMSEchoBaseUrl;

/// Builds an absolute URL string on EMSEchoBaseUrl, e.g. EMSEchoUrl(@"/echo").
NSString *EMSEchoUrl(NSString *path);

/// Test-only NSURLProtocol that simulates an echo backend in-process.
///
/// Routes (host must match EMSEchoBaseUrl):
///   /echo                      -> 200, JSON body {"method", "headers", "body"} mirroring the request
///   /customResponseCode/{code} -> {code}, JSON body {}
///   anything else              -> 404
///
/// Install it per session via +sessionConfiguration rather than registering it globally.
@interface EMSEchoURLProtocol : NSURLProtocol

/// A default session configuration with EMSEchoURLProtocol installed as the first protocol class.
+ (NSURLSessionConfiguration *)sessionConfiguration;

@end

NS_ASSUME_NONNULL_END
