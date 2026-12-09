//
//  Copyright © 2025 Emarsys. All rights reserved.
//

#import <XCTest/XCTest.h>
#import "MEDownloader.h"
#import "EMSWaiter.h"

static NSString *const kImageUrl = @"https://mobile-sdk-config-staging.gservice.emarsys.com/testing/Emarsys.png";

@interface MEDownloaderIntegrationTests : XCTestCase

@property(nonatomic, strong) MEDownloader *downloader;

@end

@implementation MEDownloaderIntegrationTests

- (void)setUp {
    _downloader = [MEDownloader new];
}

- (void)testDownloadFileFromUrl_shouldReturnError_whenUrlDoesntExist {
    __block NSError *resultError;

    XCTestExpectation *expectation = [[XCTestExpectation alloc] initWithDescription:@"wait for completion"];
    [self.downloader downloadFileFromUrl:nil
                       completionHandler:^(NSURL *destinationUrl, NSError *error) {
                           resultError = error;
                           [expectation fulfill];
                       }];
    [EMSWaiter waitForExpectations:@[expectation]
                           timeout:30];

    XCTAssertEqualObjects(resultError.localizedDescription, @"Source url doesn't exist.");
}

- (void)testDownloadFileFromUrl_shouldNotCrash_whenUrlDoesntExistAndCompletionHandlerDoesntExist {
    [self.downloader downloadFileFromUrl:nil
                       completionHandler:nil];
}

- (void)testDownloadFileFromUrl_shouldReturnError_whenUrlNotValid {
    __block NSError *resultError;

    XCTestExpectation *expectation = [[XCTestExpectation alloc] initWithDescription:@"wait for completion"];
    [self.downloader downloadFileFromUrl:[NSURL URLWithString:@""]
                       completionHandler:^(NSURL *destinationUrl, NSError *error) {
                           resultError = error;
                           [expectation fulfill];
                       }];
    [EMSWaiter waitForExpectations:@[expectation]
                           timeout:30];

    XCTAssertNotNil(resultError);
}

- (void)testDownloadFileFromUrl_shouldNotCrash_whenUrlNotValidAndCompletionHandlerDoesntExist {
    [self.downloader downloadFileFromUrl:[NSURL URLWithString:@""]
                       completionHandler:nil];

    [self waitUntilNextFinishedDownloadWithUrl:@""];
}

- (void)testDownloadFileFromUrl_shouldNotCrash_whenUrlNotSupportedAndCompletionHandlerDoesntExist {
    [self.downloader downloadFileFromUrl:[NSURL URLWithString:@"https://www.google.com"]
                       completionHandler:nil];

    [self waitUntilNextFinishedDownloadWithUrl:@"https://www.google.com"];
}

- (void)testDownloadFileFromUrl_shouldReturnDestinationUrl_whenDownloadSuccessfullyFinished {
    __block NSURL *resultUrl;

    XCTestExpectation *expectation = [[XCTestExpectation alloc] initWithDescription:@"wait for completion"];
    [self.downloader downloadFileFromUrl:[NSURL URLWithString:kImageUrl]
                       completionHandler:^(NSURL *destinationUrl, NSError *error) {
                           resultUrl = destinationUrl;
                           [expectation fulfill];
                       }];
    [EMSWaiter waitForExpectations:@[expectation]
                           timeout:30];

    XCTAssertNotNil(resultUrl);
    XCTAssertEqualObjects(resultUrl.scheme, @"file");
    XCTAssertTrue([resultUrl.pathComponents.lastObject hasSuffix:@".png"]);
}

- (void)testDownloadFileFromUrl_shouldNotCrash_whenDownloadSuccessfullyFinishedAndCompletionHandlerDoesntExist {
    [self.downloader downloadFileFromUrl:[NSURL URLWithString:kImageUrl]
                       completionHandler:nil];

    [self waitUntilNextFinishedDownloadWithUrl:kImageUrl];
}

- (void)testDownloadFileFromUrl_shouldReturnError_when404 {
    [self assertDownloadErrorWithStatusCode:404];
}

- (void)testDownloadFileFromUrl_shouldReturnError_when500 {
    [self assertDownloadErrorWithStatusCode:500];
}

- (void)testDownloadFileFromUrl_shouldReturnFileUrl_when200 {
    __block NSURL *resultUrl;
    __block NSError *resultError;

    XCTestExpectation *expectation = [[XCTestExpectation alloc] initWithDescription:@"wait for completion"];
    [self.downloader downloadFileFromUrl:[NSURL URLWithString:@"https://httpbin.org/status/200"]
                       completionHandler:^(NSURL *destinationUrl, NSError *error) {
                           resultUrl = destinationUrl;
                           resultError = error;
                           [expectation fulfill];
                       }];
    [EMSWaiter waitForExpectations:@[expectation]
                           timeout:30];

    XCTAssertNil(resultError);
    XCTAssertNotNil(resultUrl);
    XCTAssertTrue([[NSFileManager defaultManager] fileExistsAtPath:resultUrl.path]);
}

- (void)waitUntilNextFinishedDownloadWithUrl:(NSString *)url {
    XCTestExpectation *expectation = [[XCTestExpectation alloc] initWithDescription:@"wait for completion"];
    [self.downloader downloadFileFromUrl:[NSURL URLWithString:url]
                       completionHandler:^(NSURL *destinationUrl, NSError *error) {
                           [expectation fulfill];
                       }];
    [EMSWaiter waitForExpectations:@[expectation]
                           timeout:30];
}

- (void)assertDownloadErrorWithStatusCode:(NSInteger)statusCode {
    __block NSURL *resultUrl;
    __block NSError *resultError;

    NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"https://httpbin.org/status/%ld", (long) statusCode]];
    XCTestExpectation *expectation = [[XCTestExpectation alloc] initWithDescription:@"wait for completion"];
    [self.downloader downloadFileFromUrl:url
                       completionHandler:^(NSURL *destinationUrl, NSError *error) {
                           resultUrl = destinationUrl;
                           resultError = error;
                           [expectation fulfill];
                       }];
    [EMSWaiter waitForExpectations:@[expectation]
                           timeout:30];

    XCTAssertNil(resultUrl);
    XCTAssertNotNil(resultError);
    XCTAssertEqualObjects(resultError.domain, @"com.emarsys.emarsys-sdk");
    XCTAssertEqual(resultError.code, 1415);
    XCTAssertEqualObjects(resultError.localizedDescription,
            ([NSString stringWithFormat:@"Download failed with response status code: %ld", (long) statusCode]));
}

@end
