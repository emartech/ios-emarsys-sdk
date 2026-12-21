//
// Copyright (c) 2025 Emarsys. All rights reserved.
//

#import "EMSEchoURLProtocol.h"

NSString *const EMSEchoBaseUrl = @"https://echo.test";

NSString *EMSEchoUrl(NSString *path) {
    return [EMSEchoBaseUrl stringByAppendingString:path];
}

static NSString *const kCustomResponseCodePrefix = @"/customResponseCode/";

@implementation EMSEchoURLProtocol

+ (NSURLSessionConfiguration *)sessionConfiguration {
    NSURLSessionConfiguration *configuration = [NSURLSessionConfiguration defaultSessionConfiguration];
    NSMutableArray<Class> *protocolClasses = [NSMutableArray arrayWithObject:[EMSEchoURLProtocol class]];
    if (configuration.protocolClasses) {
        [protocolClasses addObjectsFromArray:configuration.protocolClasses];
    }
    configuration.protocolClasses = protocolClasses;
    return configuration;
}

+ (BOOL)canInitWithRequest:(NSURLRequest *)request {
    NSString *expectedHost = [NSURL URLWithString:EMSEchoBaseUrl].host;
    return [request.URL.host isEqualToString:expectedHost];
}

+ (NSURLRequest *)canonicalRequestForRequest:(NSURLRequest *)request {
    return request;
}

- (void)startLoading {
    NSString *path = self.request.URL.path;
    NSInteger statusCode;
    NSDictionary *responseJson;

    if ([path isEqualToString:@"/echo"]) {
        statusCode = 200;
        NSMutableDictionary *echo = [NSMutableDictionary dictionary];
        echo[@"method"] = self.request.HTTPMethod;
        echo[@"headers"] = self.request.allHTTPHeaderFields ?: @{};
        id body = [self requestBodyJson];
        if (body) {
            echo[@"body"] = body;
        }
        responseJson = echo;
    } else if ([path hasPrefix:kCustomResponseCodePrefix]) {
        statusCode = [[path substringFromIndex:kCustomResponseCodePrefix.length] integerValue];
        responseJson = @{};
    } else {
        statusCode = 404;
        responseJson = @{};
    }

    NSData *data = [NSJSONSerialization dataWithJSONObject:responseJson
                                                   options:0
                                                     error:nil];
    NSHTTPURLResponse *response = [[NSHTTPURLResponse alloc] initWithURL:self.request.URL
                                                              statusCode:statusCode
                                                             HTTPVersion:@"HTTP/1.1"
                                                            headerFields:@{@"Content-Type": @"application/json"}];
    [self.client URLProtocol:self
          didReceiveResponse:response
          cacheStoragePolicy:NSURLCacheStorageNotAllowed];
    [self.client URLProtocol:self
                 didLoadData:data];
    [self.client URLProtocolDidFinishLoading:self];
}

- (void)stopLoading {
}

// NSURLSession moves HTTPBody into HTTPBodyStream before it reaches a protocol, so read both.
- (nullable id)requestBodyJson {
    NSData *bodyData = self.request.HTTPBody;
    if (!bodyData && self.request.HTTPBodyStream) {
        NSInputStream *stream = self.request.HTTPBodyStream;
        NSMutableData *buffer = [NSMutableData data];
        uint8_t chunk[1024];
        [stream open];
        NSInteger read;
        while ((read = [stream read:chunk maxLength:sizeof(chunk)]) > 0) {
            [buffer appendBytes:chunk length:(NSUInteger) read];
        }
        [stream close];
        bodyData = buffer;
    }
    if (bodyData.length == 0) {
        return nil;
    }
    return [NSJSONSerialization JSONObjectWithData:bodyData
                                           options:NSJSONReadingFragmentsAllowed
                                             error:nil];
}

@end
