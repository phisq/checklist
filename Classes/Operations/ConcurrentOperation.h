//
//  ConcurrentOperation.h
//  Easy List
//
//  Created by olive on 02/07/18.
//

#import <Foundation/Foundation.h>
#import "ConditionalOperation.h"

/* This class encapsulates the basics of a concurrent NSOperation.
 The following webpage also describes a similar approach of abstracting a concurrent operation.
 https://williamboles.me/networking-with-nsoperation-as-your-wingman/
 */

@interface ConcurrentOperation : ConditionalOperation

- (void)finishOperation;

@end
