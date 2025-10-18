//
//  SiriAuthorizationOperation.h
//  Easy List
//
//  Created by olive on 03/07/18.
//

#import "ConcurrentOperation.h"
#import <Intents/Intents.h>

@interface SiriAuthorizationOperation : ConcurrentOperation

@property (readonly) INSiriAuthorizationStatus authorizationStatus;

@end
