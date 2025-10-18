//
//  NSDate+Util.m
//  QuickChecklist
//
//  Created by olive on 21/06/18.
//

#import "NSDate+Util.h"

@implementation NSDate (Util)

-(NSDate*)dateByRoundingSecondsToZero {
	NSCalendarUnit units = NSCalendarUnitYear|NSCalendarUnitMonth|NSCalendarUnitDay|NSCalendarUnitHour|NSCalendarUnitMinute;
	NSDateComponents *components = [[NSCalendar currentCalendar] components:units fromDate:self];
	components.second = 0;
	return [[NSCalendar currentCalendar] dateFromComponents:components];
}

@end
