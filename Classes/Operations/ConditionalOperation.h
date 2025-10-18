//
//  ConditionalOperation.h
//  Easy List
//
//  Created by olive on 04/07/18.
//

#import <Foundation/Foundation.h>

typedef BOOL(^ConditionBlock)(void);

@interface ConditionalOperation : NSOperation

@property (copy) ConditionBlock conditionBlock;

@end
