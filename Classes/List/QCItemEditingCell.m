//
//  QCItemEditingCell.m
//  QuickChecklist
//
//  Created by olive on 09/06/18.
//

#import "QCItemEditingCell.h"
#import "Util.h"
#import "MOItem+CoreDataProperties.h"
#import "Constants.h"
#import "ThemeManager.h"

const CGFloat kDatePickerHeight = 100.0f;

@interface QCItemEditingCell() <UITextFieldDelegate> {
	BOOL editingItem;
	BOOL addNextItem;
	BOOL inputTextError;
}

@property (strong, nonatomic) UIToolbar *inputAccessoryView;
@property (weak, nonatomic) IBOutlet UILabel *errorLabel;
@property (weak, nonatomic) IBOutlet UIDatePicker *datePicker;
@property (weak, nonatomic) IBOutlet UISwitch *reminderSwitch;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *pickerHeightConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *checkboxIcon;

@end
//---------------------------------------------------------

@implementation QCItemEditingCell

#pragma mark - Overridden
- (void)awakeFromNib {
    [super awakeFromNib];

	//input accessory BG color
	UIToolbar *toolbar = [[UIToolbar alloc] init];
	UIBarButtonItem *save = [[UIBarButtonItem alloc] initWithTitle:@"Done" style:UIBarButtonItemStylePlain target:self action:@selector(handleSaveAction:)];
	UIBarButtonItem *cancel = [[UIBarButtonItem alloc] initWithTitle:@"Cancel" style:UIBarButtonItemStylePlain target:self action:@selector(handleCancelAction:)];
	UIBarButtonItem *spacingItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil];
	[toolbar setItems:@[save, spacingItem, cancel]];
	[toolbar sizeToFit];
	[toolbar setTintColor:[UIColor darkGrayColor]];
	[self.textField setInputAccessoryView:toolbar];

	[self clearErrorLabelMessage];

	[self applyTheme];

	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(themeChanged:) name:ThemeDidChangeColorNotification object:nil];
}

- (void)setSelected:(BOOL)selected animated:(BOOL)animated {
    [super setSelected:selected animated:animated];

    // Configure the view for the selected state
}


#pragma mark - UI Updates
- (void)resetCell {
	addNextItem = NO;
	self.textField.text = @"";
	[self clearErrorLabelMessage];

	[self.checkboxIcon setImage:[UIImage imageNamed:@"uncheckedbox"]];
	[self.reminderSwitch setOn:NO];
	[self.datePicker setDate:[NSDate date]];
	self.pickerHeightConstraint.constant = 0;

	[self setEditingItem:NO];
}


- (void)showItem:(MOItem*)item {
	addNextItem = NO;

	__block NSString *name = nil;
	__block BOOL completed = NO;
	__block NSDate *reminderDate = nil;

	[item.managedObjectContext performBlockAndWait:^{
		name = item.name;
		completed = item.completed;
		reminderDate = item.reminderDate;
	}];

	self.textField.text = name;
	[self clearErrorLabelMessage];

	NSString *imageName = completed?@"checkedbox":@"uncheckedbox";
	[self.checkboxIcon setImage:[UIImage imageNamed:imageName]];
	[self.reminderSwitch setOn:(reminderDate!=nil)];
	self.datePicker.date = reminderDate?reminderDate:[NSDate date];
	self.pickerHeightConstraint.constant = self.reminderSwitch.on?kDatePickerHeight:0;

	[self setEditingItem:YES];
}


- (void)setEditingItem:(BOOL)flag {
	editingItem = flag;
	if(editingItem) {
		[self.textField setReturnKeyType:UIReturnKeyDone];
	} else {
		[self.textField setReturnKeyType:UIReturnKeyNext];
	}
}


- (void)updateErrorLabelMessage:(NSString*)message {
	self.errorLabel.text = message;
	inputTextError = YES;
	[self.delegate itemEditingCellNeedsReload:self];
}


- (void)clearErrorLabelMessage {
	self.errorLabel.text = @"";
	inputTextError = NO;
	[self.delegate itemEditingCellNeedsReload:self];
}


#pragma mark - UITextFieldDelegate
- (void)textFieldDidBeginEditing:(UITextField *)textField {
}


- (BOOL)textFieldShouldReturn:(UITextField *)textField {
	if(textField == self.textField) {
		if(!editingItem) {
			addNextItem = YES;
		}
		[self validateAndProcessInput];
	}
	return YES;
}


- (BOOL)textField:(UITextField *)textField shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)replacementText {
	if(textField == self.textField) {
		NSInteger remainingChars = ITEM_NAME_MAX_LENGTH-(textField.text.length-range.length+replacementText.length);
		if(remainingChars>=0) {
			if(remainingChars == 0) {
				NSString *message = [NSString stringWithFormat:@"Maximum length (%d chars) reached.", ITEM_NAME_MAX_LENGTH];
				[self updateErrorLabelMessage:message];
			} else if(remainingChars == 1) {
				[self updateErrorLabelMessage:@"One more character allowed."];
			} else if(remainingChars <= 5) {
				NSString *message = [NSString stringWithFormat:@"%ld more characters allowed.", (long)remainingChars];
				[self updateErrorLabelMessage:message];
			} else {
				if(inputTextError) {
					[self clearErrorLabelMessage];
				}
			}
		} else {
			NSString *message = [NSString stringWithFormat:@"Maximum length (%d chars) reached.", ITEM_NAME_MAX_LENGTH];
			[self updateErrorLabelMessage:message];
		}
		return (remainingChars>=0);
	}
	return YES;
}


#pragma mark - IB Actions
- (IBAction)reminderSwitchToggle:(id)sender {
	CGFloat height = self.reminderSwitch.on?kDatePickerHeight:0;
	[self layoutIfNeeded];
	[self.pickerHeightConstraint setConstant:height];
	[UIView animateWithDuration:0.3f animations:^{
		[self layoutIfNeeded];
	}];
	if(self.delegate) {
		[self.delegate itemEditingCellNeedsReload:self];
	}
}


- (void)handleCancelAction:(id)sender {
	[self.textField resignFirstResponder];
	if(self.delegate) {
		[self.delegate itemEditingCellDidCancel:self];
	}
}


- (void)handleSaveAction:(id)sender {
	[self validateAndProcessInput];
}


#pragma mark - Save Folder
- (void)validateAndProcessInput {
	NSString *message = nil;
	if([self.delegate itemEditingCell:self canCreateItemWithName:self.textField.text validtionMessage:&message]) {
		if(!addNextItem) {
			[self.textField resignFirstResponder];
		}

		if(self.delegate) {
			NSDate *date = self.reminderSwitch.on?self.datePicker.date:nil;
			if(editingItem) {
				[self.delegate itemEditingCell:self didUpdateItemName:self.textField.text withReminder:date];
			} else {
				[self.delegate itemEditingCell:self didInputItemName:self.textField.text withReminder:date addNext:addNextItem];
			}
		}
	} else if(message) {
		if(addNextItem) {
			addNextItem = NO;
		}
		[self updateErrorLabelMessage:message];
	}
}


#pragma mark - Theme Change
- (void) themeChanged:(NSNotification*)notification {
	dispatch_async(dispatch_get_main_queue(), ^{
		[self applyTheme];
	});
}


- (void)applyTheme {
	UIColor *themeColor = [ThemeManager sharedManager].themeColor;
	[self.textField.inputAccessoryView setBackgroundColor:themeColor];
	[self.reminderSwitch setOnTintColor:themeColor];
	[self.contentView setBackgroundColor:[themeColor colorWithAlphaComponent:0.1f]];
}


@end
