//
//  Copyright (c) 2017 Emarsys. All rights reserved.
//

#import <OCMock/OCMock.h>
#import "EMSRequestModelBuilder.h"
#import "EMSSQLiteHelper.h"
#import "EMSSqliteSchemaHandler.h"
#import "EMSSchemaContract.h"
#import "EMSWorkerProtocol.h"
#import "EMSDefaultWorker.h"
#import "FakeCompletionHandler.h"
#import "FakeConnectionWatchdog.h"
#import "EMSRequestModelRepository.h"
#import "EMSShardRepository.h"
#import "EMSFilterByNothingSpecification.h"
#import "EMSTimestampProvider.h"
#import "EMSUUIDProvider.h"
#import "EMSCompletionMiddleware.h"
#import "EMSRequestManager.h"
#import "EMSWaiter.h"
#import "EMSRESTClientCompletionProxyFactory.h"
#import "EMSMobileEngageNullSafeBodyParser.h"
#import "XCTestCase+Helper.h"
#import "EmarsysTestUtils.h"
#import "EMSEchoURLProtocol.h"
#import "EMSAbstractResponseHandler.h"

#define TEST_DB_PATH [[NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject] stringByAppendingPathComponent:@"TestDB.db"]

@interface OfflineTests : XCTestCase

@property(nonatomic, strong) EMSSQLiteHelper *helper;
@property(nonatomic, strong) EMSRequestModelRepository *requestModelRepository;
@property(nonatomic, strong) EMSShardRepository *shardRepository;
@property(nonatomic, strong) NSOperationQueue *queue;
@property(nonatomic, strong) XCTestExpectation *responseProcessedExpectation;
@property(nonatomic, strong) NSMutableArray<NSNumber *> *responseStatuses;
@property(nonatomic, strong) id workerObserver;

@end

@implementation OfflineTests

- (void)setUp {
    NSOperationQueue *dbQueue = [self createTestOperationQueue];
    _helper = [[EMSSQLiteHelper alloc] initWithDatabasePath:TEST_DB_PATH
                                             schemaDelegate:[EMSSqliteSchemaHandler new]
                                             operationQueue:dbQueue];
    [self.helper open];
    
    _queue = [self createTestOperationQueue];
    
    [EmarsysTestUtils clearDb:self.helper];
    
    _requestModelRepository = [[EMSRequestModelRepository alloc] initWithDbHelper:self.helper
                                                                   operationQueue:self.queue];
    _shardRepository = [EMSShardRepository new];
}

- (void)tearDown {
    __weak typeof(self) weakSelf = self;
    [self.queue addOperationWithBlock:^{
        [EmarsysTestUtils clearDb:weakSelf.helper];
    }];
    [self waitATickOnOperationQueue:self.queue];
    [EmarsysTestUtils tearDownOperationQueue:self.queue];
    [self.workerObserver stopMocking];
}

- (void)testShouldReceive3Response_when3RequestHasBeenSent{
    EMSRequestModel *model1 = [EMSRequestModel makeWithBuilder:^(EMSRequestModelBuilder *builder) {
        [builder setUrl:EMSEchoUrl(@"/echo")];
        [builder setMethod:HTTPMethodGET];
    }
                                             timestampProvider:[EMSTimestampProvider new]
                                                  uuidProvider:[EMSUUIDProvider new]];
    EMSRequestModel *model2 = [EMSRequestModel makeWithBuilder:^(EMSRequestModelBuilder *builder) {
        [builder setUrl:EMSEchoUrl(@"/echo")];
        [builder setMethod:HTTPMethodGET];
    }
                                             timestampProvider:[EMSTimestampProvider new]
                                                  uuidProvider:[EMSUUIDProvider new]];
    EMSRequestModel *model3 = [EMSRequestModel makeWithBuilder:^(EMSRequestModelBuilder *builder) {
        [builder setUrl:EMSEchoUrl(@"/echo")];
        [builder setMethod:HTTPMethodGET];
    }
                                             timestampProvider:[EMSTimestampProvider new]
                                                  uuidProvider:[EMSUUIDProvider new]];
    
    FakeConnectionWatchdog *watchdog = [[FakeConnectionWatchdog alloc] initWithOperationQueue:self.queue
                                                                          connectionResponses:@[@YES, @YES, @YES]
                                                                                  expectation:nil];
    FakeCompletionHandler *completionHandler = [FakeCompletionHandler new];
    EMSRequestManager *manager = [self createRequestManagerWithOperationQueue:self.queue
                                                                   repository:self.requestModelRepository
                                                                     watchdog:watchdog
                                                                 successBlock:completionHandler.successBlock errorBlock:completionHandler.errorBlock];
    
    XCTestExpectation *expectation = [[XCTestExpectation alloc] initWithDescription:@"waitForResult"];
    [expectation setExpectedFulfillmentCount:3];
    [manager submitRequestModel:model1
            withCompletionBlock:^(NSError *error) {
        [expectation fulfill];
    }];
    [manager submitRequestModel:model2
            withCompletionBlock:^(NSError *error) {
        [expectation fulfill];
    }];
    [manager submitRequestModel:model3
            withCompletionBlock:^(NSError *error) {
        [expectation fulfill];
    }];
    
    [EMSWaiter waitForExpectations:@[expectation]];
}

- (void)testShouldReceive0Response_requestModelRepositoryCount3When3RequestSentAndThereIsNoInternetConnection{
    EMSRequestModel *model1 = [EMSRequestModel makeWithBuilder:^(EMSRequestModelBuilder *builder) {
        [builder setUrl:EMSEchoUrl(@"/echo")];
        [builder setMethod:HTTPMethodGET];
    }
                                             timestampProvider:[EMSTimestampProvider new]
                                                  uuidProvider:[EMSUUIDProvider new]];
    EMSRequestModel *model2 = [EMSRequestModel makeWithBuilder:^(EMSRequestModelBuilder *builder) {
        [builder setUrl:EMSEchoUrl(@"/echo")];
        [builder setMethod:HTTPMethodGET];
    }
                                             timestampProvider:[EMSTimestampProvider new]
                                                  uuidProvider:[EMSUUIDProvider new]];
    EMSRequestModel *model3 = [EMSRequestModel makeWithBuilder:^(EMSRequestModelBuilder *builder) {
        [builder setUrl:EMSEchoUrl(@"/echo")];
        [builder setMethod:HTTPMethodGET];
    }
                                             timestampProvider:[EMSTimestampProvider new]
                                                  uuidProvider:[EMSUUIDProvider new]];
    
    XCTestExpectation *watchdogExpectation = [[XCTestExpectation alloc] initWithDescription:@"waitForConnectionWatchdog"];
    [watchdogExpectation setExpectedFulfillmentCount:3];
    FakeConnectionWatchdog *watchdog = [[FakeConnectionWatchdog alloc] initWithOperationQueue:self.queue
                                                                          connectionResponses:@[@NO, @NO, @NO]
                                                                                  expectation:watchdogExpectation];
    FakeCompletionHandler *completionHandler = [FakeCompletionHandler new];
    EMSRequestManager *manager = [self createRequestManagerWithOperationQueue:self.queue
                                                                   repository:self.requestModelRepository
                                                                     watchdog:watchdog
                                                                 successBlock:completionHandler.successBlock errorBlock:completionHandler.errorBlock];
    
    [manager submitRequestModel:model1
            withCompletionBlock:nil];
    [manager submitRequestModel:model2
            withCompletionBlock:nil];
    [manager submitRequestModel:model3
            withCompletionBlock:nil];
    
    [EMSWaiter waitForExpectations:@[watchdogExpectation]];
    
    XCTAssertTrue(watchdog.isConnectedCallCount.intValue >= 3);
    XCTAssertEqualObjects(completionHandler.successCount, @0);
    XCTAssertEqualObjects(completionHandler.errorCount, @0);
    
    [self assertForItemsCountInDbWithExpectedItemsCount:3
                                         operationQueue:self.queue
                                 requestModelRepository:self.requestModelRepository];
}

- (void)testShouldReceive2Response_requestModelRepositoryCount1When3RequestSentAndConnectionsAreYES_YES_NO {
    EMSRequestModel *model1 = [EMSRequestModel makeWithBuilder:^(EMSRequestModelBuilder *builder) {
        [builder setUrl:EMSEchoUrl(@"/echo")];
        [builder setMethod:HTTPMethodGET];
    }
                                             timestampProvider:[EMSTimestampProvider new]
                                                  uuidProvider:[EMSUUIDProvider new]];
    EMSRequestModel *model2 = [EMSRequestModel makeWithBuilder:^(EMSRequestModelBuilder *builder) {
        [builder setUrl:EMSEchoUrl(@"/echo")];
        [builder setMethod:HTTPMethodGET];
    }
                                             timestampProvider:[EMSTimestampProvider new]
                                                  uuidProvider:[EMSUUIDProvider new]];
    EMSRequestModel *model3 = [EMSRequestModel makeWithBuilder:^(EMSRequestModelBuilder *builder) {
        [builder setUrl:EMSEchoUrl(@"/echo")];
        [builder setMethod:HTTPMethodGET];
    }
                                             timestampProvider:[EMSTimestampProvider new]
                                                  uuidProvider:[EMSUUIDProvider new]];
    
    XCTestExpectation *watchdogExpectation = [[XCTestExpectation alloc] initWithDescription:@"waitForConnectionWatchdog"];
    [watchdogExpectation setExpectedFulfillmentCount:3];
    FakeConnectionWatchdog *watchdog = [[FakeConnectionWatchdog alloc] initWithOperationQueue:self.queue
                                                                          connectionResponses:@[@YES, @YES, @NO]
                                                                                  expectation:watchdogExpectation];
    FakeCompletionHandler *completionHandler = [FakeCompletionHandler new];
    EMSRequestManager *manager = [self createRequestManagerWithOperationQueue:self.queue
                                                                   repository:self.requestModelRepository
                                                                     watchdog:watchdog
                                                                 successBlock:completionHandler.successBlock errorBlock:completionHandler.errorBlock];
    
    XCTestExpectation *completionBlockExpectation = [[XCTestExpectation alloc] initWithDescription:@"waitForCompletionBlocks"];
    [completionBlockExpectation setExpectedFulfillmentCount:2];
    [manager submitRequestModel:model1
            withCompletionBlock:^(NSError *error) {
        [completionBlockExpectation fulfill];
    }];
    [manager submitRequestModel:model2
            withCompletionBlock:^(NSError *error) {
        [completionBlockExpectation fulfill];
    }];
    [manager submitRequestModel:model3
            withCompletionBlock:nil];
    
    [EMSWaiter waitForExpectations:@[watchdogExpectation, completionBlockExpectation]];
    
    XCTAssertEqualObjects(watchdog.isConnectedCallCount, @3);
    XCTAssertEqualObjects(completionHandler.successCount, @2);
    XCTAssertEqualObjects(completionHandler.errorCount, @0);
    
    [self assertForItemsCountInDbWithExpectedItemsCount:1
                                         operationQueue:self.queue
                                 requestModelRepository:self.requestModelRepository];
}

- (void)testShouldStopTheWorkerWhenResponseIs500{
    self.responseProcessedExpectation = [[XCTestExpectation alloc] initWithDescription:@"both responses processed"];
    self.responseProcessedExpectation.expectedFulfillmentCount = 2;
    EMSRequestModel *model1 = [EMSRequestModel makeWithBuilder:^(EMSRequestModelBuilder *builder) {
        [builder setUrl:EMSEchoUrl(@"/echo")];
        [builder setMethod:HTTPMethodGET];
    }
                                             timestampProvider:[EMSTimestampProvider new]
                                                  uuidProvider:[EMSUUIDProvider new]];
    EMSRequestModel *model2 = [EMSRequestModel makeWithBuilder:^(EMSRequestModelBuilder *builder) {
        [builder setUrl:EMSEchoUrl(@"/customResponseCode/500")];
        [builder setMethod:HTTPMethodGET];
    }
                                             timestampProvider:[EMSTimestampProvider new]
                                                  uuidProvider:[EMSUUIDProvider new]];
    EMSRequestModel *model3 = [EMSRequestModel makeWithBuilder:^(EMSRequestModelBuilder *builder) {
        [builder setUrl:EMSEchoUrl(@"/echo")];
        [builder setMethod:HTTPMethodGET];
    }
                                             timestampProvider:[EMSTimestampProvider new]
                                                  uuidProvider:[EMSUUIDProvider new]];
    
    XCTestExpectation *watchdogExpectation = [[XCTestExpectation alloc] initWithDescription:@"waitForConnectionWatchdog"];
    [watchdogExpectation setExpectedFulfillmentCount:2];
    FakeConnectionWatchdog *watchdog = [[FakeConnectionWatchdog alloc] initWithOperationQueue:self.queue
                                                                          connectionResponses:@[@YES, @YES, @YES]
                                                                                  expectation:watchdogExpectation];
    FakeCompletionHandler *completionHandler = [FakeCompletionHandler new];
    EMSRequestManager *manager = [self createRequestManagerWithOperationQueue:self.queue
                                                                   repository:self.requestModelRepository
                                                                     watchdog:watchdog
                                                                 successBlock:completionHandler.successBlock errorBlock:completionHandler.errorBlock];
    
    XCTestExpectation *completionBlockExpectation = [[XCTestExpectation alloc] initWithDescription:@"waitForCompletionBlocks"];
    [completionBlockExpectation setExpectedFulfillmentCount:1];
    [manager submitRequestModel:model1
            withCompletionBlock:^(NSError *error) {
        [completionBlockExpectation fulfill];
    }];
    [manager submitRequestModel:model2
            withCompletionBlock:nil];
    [manager submitRequestModel:model3
            withCompletionBlock:nil];
    
    [EMSWaiter waitForExpectations:@[watchdogExpectation, completionBlockExpectation, self.responseProcessedExpectation]];
    
    XCTAssertEqualObjects(watchdog.isConnectedCallCount, @2);
    XCTAssertEqualObjects(completionHandler.successCount, @1);
    XCTAssertEqualObjects(completionHandler.errorCount, @0);
    XCTAssertEqualObjects(self.responseStatuses, (@[@200, @500]));
    
    [self assertForItemsCountInDbWithExpectedItemsCount:2
                                         operationQueue:self.queue
                                 requestModelRepository:self.requestModelRepository];
}

- (void)testShouldNotStopTheWorkerWhenResponseIs4xx {
    EMSRequestModel *model1 = [EMSRequestModel makeWithBuilder:^(EMSRequestModelBuilder *builder) {
        [builder setUrl:EMSEchoUrl(@"/echo")];
        [builder setMethod:HTTPMethodGET];
    }
                                             timestampProvider:[EMSTimestampProvider new]
                                                  uuidProvider:[EMSUUIDProvider new]];
    EMSRequestModel *model2 = [EMSRequestModel makeWithBuilder:^(EMSRequestModelBuilder *builder) {
        [builder setUrl:EMSEchoUrl(@"/customResponseCode/404")];
        [builder setMethod:HTTPMethodGET];
    }
                                             timestampProvider:[EMSTimestampProvider new]
                                                  uuidProvider:[EMSUUIDProvider new]];
    EMSRequestModel *model3 = [EMSRequestModel makeWithBuilder:^(EMSRequestModelBuilder *builder) {
        [builder setUrl:EMSEchoUrl(@"/echo")];
        [builder setMethod:HTTPMethodGET];
    }
                                             timestampProvider:[EMSTimestampProvider new]
                                                  uuidProvider:[EMSUUIDProvider new]];
    
    XCTestExpectation *watchdogExpectation = [[XCTestExpectation alloc] initWithDescription:@"waitForConnectionWatchdog"];
    [watchdogExpectation setExpectedFulfillmentCount:4];
    FakeConnectionWatchdog *watchdog = [[FakeConnectionWatchdog alloc] initWithOperationQueue:self.queue
                                                                          connectionResponses:@[@YES, @YES, @YES]
                                                                                  expectation:watchdogExpectation];
    FakeCompletionHandler *completionHandler = [FakeCompletionHandler new];
    EMSRequestManager *manager = [self createRequestManagerWithOperationQueue:self.queue
                                                                   repository:self.requestModelRepository
                                                                     watchdog:watchdog
                                                                 successBlock:completionHandler.successBlock errorBlock:completionHandler.errorBlock];
    
    XCTestExpectation *completionBlockExpectation = [[XCTestExpectation alloc] initWithDescription:@"waitForCompletionBlocks"];
    completionBlockExpectation.expectedFulfillmentCount = 2;
    
    [manager submitRequestModel:model1
            withCompletionBlock:^(NSError *error) {
        [completionBlockExpectation fulfill];
    }];
    [manager submitRequestModel:model2
            withCompletionBlock:nil];
    [manager submitRequestModel:model3
            withCompletionBlock:^(NSError *error) {
        [completionBlockExpectation fulfill];
    }];
    
    [EMSWaiter waitForExpectations:@[watchdogExpectation, completionBlockExpectation]];
    
    XCTAssertEqualObjects(watchdog.isConnectedCallCount, @4);
    XCTAssertEqualObjects(completionHandler.successCount, @2);
    XCTAssertEqualObjects(completionHandler.errorCount, @1);
    
    [self assertForItemsCountInDbWithExpectedItemsCount:0
                                         operationQueue:self.queue
                                 requestModelRepository:self.requestModelRepository];
}

- (void)testShouldStopTheWorkerWhenResponseIs408 {
    self.responseProcessedExpectation = [[XCTestExpectation alloc] initWithDescription:@"both responses processed"];
    self.responseProcessedExpectation.expectedFulfillmentCount = 2;
    EMSRequestModel *model1 = [EMSRequestModel makeWithBuilder:^(EMSRequestModelBuilder *builder) {
        [builder setUrl:EMSEchoUrl(@"/echo")];
        [builder setMethod:HTTPMethodGET];
    }
                                             timestampProvider:[EMSTimestampProvider new]
                                                  uuidProvider:[EMSUUIDProvider new]];
    EMSRequestModel *model2 = [EMSRequestModel makeWithBuilder:^(EMSRequestModelBuilder *builder) {
        [builder setUrl:EMSEchoUrl(@"/customResponseCode/408")];
        [builder setMethod:HTTPMethodGET];
    }
                                             timestampProvider:[EMSTimestampProvider new]
                                                  uuidProvider:[EMSUUIDProvider new]];
    EMSRequestModel *model3 = [EMSRequestModel makeWithBuilder:^(EMSRequestModelBuilder *builder) {
        [builder setUrl:EMSEchoUrl(@"/echo")];
        [builder setMethod:HTTPMethodGET];
    }
                                             timestampProvider:[EMSTimestampProvider new]
                                                  uuidProvider:[EMSUUIDProvider new]];
    
    XCTestExpectation *watchdogExpectation = [[XCTestExpectation alloc] initWithDescription:@"waitForConnectionWatchdog"];
    [watchdogExpectation setExpectedFulfillmentCount:2];
    FakeConnectionWatchdog *watchdog = [[FakeConnectionWatchdog alloc] initWithOperationQueue:self.queue
                                                                          connectionResponses:@[@YES, @YES, @YES]
                                                                                  expectation:watchdogExpectation];
    FakeCompletionHandler *completionHandler = [FakeCompletionHandler new];
    EMSRequestManager *manager = [self createRequestManagerWithOperationQueue:self.queue
                                                                   repository:self.requestModelRepository
                                                                     watchdog:watchdog
                                                                 successBlock:completionHandler.successBlock errorBlock:completionHandler.errorBlock];
    
    XCTestExpectation *completionBlockExpectation = [[XCTestExpectation alloc] initWithDescription:@"waitForCompletionBlocks"];
    completionBlockExpectation.expectedFulfillmentCount = 1;
    
    [manager submitRequestModel:model1
            withCompletionBlock:^(NSError *error) {
        [completionBlockExpectation fulfill];
    }];
    [manager submitRequestModel:model2
            withCompletionBlock:nil];
    [manager submitRequestModel:model3
            withCompletionBlock:nil];
    
    [EMSWaiter waitForExpectations:@[watchdogExpectation, completionBlockExpectation, self.responseProcessedExpectation]];
    
    XCTAssertEqualObjects(watchdog.isConnectedCallCount, @2);
    XCTAssertEqualObjects(completionHandler.successCount, @1);
    XCTAssertEqualObjects(completionHandler.errorCount, @0);
    XCTAssertEqualObjects(self.responseStatuses, (@[@200, @408]));
    
    [self assertForItemsCountInDbWithExpectedItemsCount:2
                                         operationQueue:self.queue
                                 requestModelRepository:self.requestModelRepository];
}

- (EMSRequestManager *)createRequestManagerWithOperationQueue:(NSOperationQueue *)operationQueue
                                                   repository:(id <EMSRequestModelRepositoryProtocol>)repository
                                                     watchdog:(EMSConnectionWatchdog *)watchdog
                                                 successBlock:(CoreSuccessBlock)successBlock
                                                   errorBlock:(CoreErrorBlock)errorBlock {
    EMSCompletionMiddleware *middleware = [[EMSCompletionMiddleware alloc] initWithSuccessBlock:successBlock
                                                                                     errorBlock:errorBlock];
    
    NSURLSessionConfiguration *sessionConfiguration = [EMSEchoURLProtocol sessionConfiguration];
    [sessionConfiguration setTimeoutIntervalForRequest:60.0];
    [sessionConfiguration setHTTPCookieStorage:nil];
    NSURLSession *session = [NSURLSession sessionWithConfiguration:sessionConfiguration
                                                          delegate:nil
                                                     delegateQueue:operationQueue];
    
    EMSMobileEngageNullSafeBodyParser *mobileEngageNullSafeBodyParser = [[EMSMobileEngageNullSafeBodyParser alloc] initWithEndpoint:OCMClassMock([EMSEndpoint class])];
    NSArray *responseHandlers = nil;
    if (self.responseProcessedExpectation) {
        self.responseStatuses = [NSMutableArray array];
        NSMutableArray<NSNumber *> *responseStatuses = self.responseStatuses;
        EMSAbstractResponseHandler *responseHandler = OCMClassMock([EMSAbstractResponseHandler class]);
        OCMStub([responseHandler processResponse:[OCMArg any]]).andDo(^(NSInvocation *invocation) {
            __unsafe_unretained EMSResponseModel *response;
            [invocation getArgument:&response atIndex:2];
            [responseStatuses addObject:@(response.statusCode)];
        });
        responseHandlers = @[responseHandler];
    }
    
    EMSRESTClient *restClient = [[EMSRESTClient alloc] initWithSession:session
                                                                 queue:operationQueue
                                                     timestampProvider:[EMSTimestampProvider new]
                                                     additionalHeaders:nil
                                                   requestModelMappers:nil
                                                      responseHandlers:responseHandlers
                                                mobileEngageBodyParser:mobileEngageNullSafeBodyParser];
    EMSRESTClientCompletionProxyFactory *proxyFactory = [[EMSRESTClientCompletionProxyFactory alloc] initWithRequestRepository:repository
                                                                                                                operationQueue:operationQueue
                                                                                                           defaultSuccessBlock:middleware.successBlock
                                                                                                             defaultErrorBlock:middleware.errorBlock];
    EMSDefaultWorker *worker = [[EMSDefaultWorker alloc] initWithOperationQueue:operationQueue
                                                              requestRepository:repository
                                                             connectionWatchdog:watchdog
                                                                     restClient:restClient
                                                                     errorBlock:middleware.errorBlock
                                                                   proxyFactory:proxyFactory];
    if (self.responseProcessedExpectation) {
        self.workerObserver = OCMPartialMock(worker);
        XCTestExpectation *processedExpectation = self.responseProcessedExpectation;
        OCMStub([self.workerObserver unlock]).andForwardToRealObject().andDo(^(NSInvocation *invocation) {
            [processedExpectation fulfill];
        });
    }
    
    return [[EMSRequestManager alloc] initWithCoreQueue:operationQueue
                                   completionMiddleware:middleware
                                             restClient:restClient
                                                 worker:worker
                                      requestRepository:repository
                                        shardRepository:[EMSShardRepository new]
                                           proxyFactory:proxyFactory];
}

- (void)assertForItemsCountInDbWithExpectedItemsCount:(int)expectedItemsCount
                                       operationQueue:(NSOperationQueue *)operationQueue
                               requestModelRepository:(EMSRequestModelRepository *)requestModelRepository {
    __block NSArray<EMSRequestModel *> *items = nil;
    XCTestExpectation *itemsExpectation = [[XCTestExpectation alloc] initWithDescription:@"waitForQueryResult"];
    [operationQueue addOperationWithBlock:^{
        items = [requestModelRepository query:[EMSFilterByNothingSpecification new]];
        [itemsExpectation fulfill];
    }];
    [EMSWaiter waitForExpectations:@[itemsExpectation]];
    XCTAssertEqual([items count], expectedItemsCount);
}

@end
