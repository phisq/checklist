//
//  TaskCell.m
//  iOSApps
//
//  Created by olive on 1/9/12.
//  Copyright (c) 2012 __MyCompanyName__. All rights reserved.
//

#import "ItemCell.h"
#import "MOItem+CoreDataProperties.h"
#import "MOItem+Util.h"
#import "Util.h"

//---------------------------------------------------------

@interface ItemCell() {
	BOOL isEditingTableView;
}

@property (nonatomic, strong) IBOutlet UILabel *taskNameLabel;
@property (strong, nonatomic) IBOutlet UIImageView *checkbox;
@property (weak, nonatomic) IBOutlet UILabel *dateLabel;
@property (weak, nonatomic) IBOutlet UIImageView *reminderIcon;

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *itemNameAndBottomSpacingCosntraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *dateLabelAndBottomSpacingConstraint;

@end
//---------------------------------------------------------

@implementation ItemCell

- (void)awakeFromNib {
	[super awakeFromNib];
	[self setBackgroundColor:[UIColor clearColor]];
	[self.contentView setBackgroundColor:[UIColor clearColor]];
}


- (void)showItem:(MOItem*)item {
	__block NSString *name = nil;
	__block BOOL completed = NO;
	__block NSString *reminderDateText = nil;

	[item.managedObjectContext performBlockAndWait:^{
		name = item.name;
		completed = item.completed;
		if(item.reminderDate) {
			reminderDateText = item.reminderDateText;
		}
	}];

	[self.taskNameLabel setText:name];
	[self.taskNameLabel setTextColor:completed?UIColor.lightGrayColor:UIColor.blackColor];

	if(completed) {
		[self.checkbox setImage:[UIImage imageNamed:@"checkedbox"]];
		[self hideReminderDate:YES];
	} else {
		[self.checkbox setImage:[UIImage imageNamed:@"uncheckedbox"]];
		if(reminderDateText) {
			[self hideReminderDate:NO];
			[self.dateLabel setText:reminderDateText];
		} else {
			[self hideReminderDate:YES];
		}
	}
	[self layoutIfNeeded];
}


- (void)hideReminderDate:(BOOL)hide {
	[self.reminderIcon setHidden:hide];
	[self.dateLabel setHidden:hide];

	//https://stackoverflow.com/questions/32464370/removing-subviews-from-a-uitableviewcell-with-autolayout
	//The above SO post has a similar question where a UIView has to be shown/hidden based on certain conditions. Like we have to show/hide reminder date based on whether or not the task has a reminder date. This can be achieved by setting appropriate constraints and adjusting their priorities instead of having to add/remove the subviews (reminder date label in this case).
	if(hide) {
		[self.dateLabelAndBottomSpacingConstraint setPriority:UILayoutPriorityDefaultLow];
		[self.itemNameAndBottomSpacingCosntraint setPriority:UILayoutPriorityDefaultHigh];
	} else {
		[self.dateLabelAndBottomSpacingConstraint setPriority:UILayoutPriorityDefaultHigh];
		[self.itemNameAndBottomSpacingCosntraint setPriority:UILayoutPriorityDefaultLow];
	}
	[self layoutIfNeeded];
}


@end
