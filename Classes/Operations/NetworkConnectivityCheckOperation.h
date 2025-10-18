//
//  NetworkConnectivityCheckOperation.h
//  Easy List
//
//  Created by olive on 26/07/18.
//

#import "ConcurrentOperation.h"

@interface NetworkConnectivityCheckOperation : ConcurrentOperation

@property (readonly) BOOL connected;

@end
