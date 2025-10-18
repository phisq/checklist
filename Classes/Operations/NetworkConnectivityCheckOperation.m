//
//  NetworkConnectivityCheckOperation.m
//  Easy List
//
//  Created by olive on 26/07/18.
//

#import "NetworkConnectivityCheckOperation.h"
#import "Reachability.h"

@interface NetworkConnectivityCheckOperation ()

@property BOOL connected;

@end
//---------------------------------------------------------

@implementation NetworkConnectivityCheckOperation

- (void)main {
	Reachability *reachability = [Reachability reachabilityForInternetConnection];
	self.connected = ([reachability currentReachabilityStatus] == NotReachable);
}

@end
