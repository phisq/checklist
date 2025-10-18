//
//  CLTextInputCell.m
//  QuickChecklist
//
//  Created by olive on 09/06/18.
//

#import "QCListEditingCell.h"
#import "Util.h"
#import "ThemeManager.h"
#import "MOList+CoreDataProperties.h"
#import "Constants.h"

const CGFloat alphaDeselectedIcon = 0.4f;

@interface QCListEditingCell() <UITextFieldDelegate> {
	BOOL editingFolder;
	BOOL inputTextError;
	NSUInteger indexSelectedIcon;
}

@property (strong, nonatomic) UIToolbar *inputAccessoryView;
@property (weak, nonatomic) IBOutlet UIStackView *iconsStackView;
@property (weak, nonatomic) IBOutlet UILabel *errorLabel;
@property (weak, nonatomic) IBOutlet UIScrollView *scrollView;
@property (weak, nonatomic) IBOutlet UIImageView *iconView;

@end
//---------------------------------------------------------

@implementation QCListEditingCell

#pragma mark - Overridden
- (void)awakeFromNib {
    [super awakeFromNib];

	UIColor *themeColor = [ThemeManager sharedManager].themeColor;
	[self.contentView setBackgroundColor:[themeColor colorWithAlphaComponent:0.1f]];

	indexSelectedIcon = 0; //the first icon in the icon scroller is added to the stackview in the storyboard
	//icons
	for(NSUInteger i=1; i<NUM_LIST_ICONS; i++) {
		UIImage *icon = [UIImage imageNamed:[NSString stringWithFormat: @"%lu.png", (unsigned long)i]];
		UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
		[button setImage:icon forState:UIControlStateNormal];
		[button setAlpha:alphaDeselectedIcon];
		[button addTarget:self action:@selector(handleFolderIconSelection:) forControlEvents:UIControlEventTouchUpInside];
		[self.iconsStackView addArrangedSubview:button];
	}

	//input accessory BG color
	UIToolbar *toolbar = [[UIToolbar alloc] init];
	UIBarButtonItem *save = [[UIBarButtonItem alloc] initWithTitle:@"Done" style:UIBarButtonItemStylePlain target:self action:@selector(handleSaveAction:)];
	UIBarButtonItem *cancel = [[UIBarButtonItem alloc] initWithTitle:@"Cancel" style:UIBarButtonItemStylePlain target:self action:@selector(handleCancelAction:)];
	UIBarButtonItem *spacingItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil];
	[toolbar setItems:@[save, spacingItem, cancel]];
	[toolbar sizeToFit];
	[toolbar setTintColor:[UIColor darkGrayColor]];
	[self.textField setInputAccessoryView:toolbar];

	[self.textField.inputAccessoryView setBackgroundColor:[ThemeManager sharedManager].themeColor];

	[self clearErrorLabelMessage];

	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(themeChanged:) name:ThemeDidChangeColorNotification object:nil];
}


- (void)setSelected:(BOOL)selected animated:(BOOL)animated {
    [super setSelected:selected animated:animated];

    // Configure the view for the selected state
}


#pragma mark - UI Updates
- (void)flashScrollIndicator {
	[self.scrollView flashScrollIndicators];
}


- (void)resetCell {
	self.textField.text = @"";
	[self clearErrorLabelMessage];

	//reset selected icon
	indexSelectedIcon = 0;
	NSUInteger temp = indexSelectedIcon;
	[self.iconsStackView.arrangedSubviews enumerateObjectsUsingBlock:^(__kindof UIView * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
		UIButton *button = (UIButton*)obj;
		if(idx == temp) {
			button.alpha = 1.0f;
		} else {
			button.alpha = alphaDeselectedIcon;
		}
	}];

	//reset folder icon
	UIImage *icon = [UIImage imageNamed:[NSString stringWithFormat: @"%lu.png", (unsigned long)indexSelectedIcon]];
	[self.iconView setImage:icon];

	editingFolder = NO;
}


- (void)showList:(MOList*)list {
	editingFolder = YES;

	__block NSString *name = nil;
	__block NSUInteger iconIndex = 0;
	
	[list.managedObjectContext performBlockAndWait:^{
		name = list.name;
		iconIndex = list.iconIndex;
	}];

	self.textField.text = name;
	[self clearErrorLabelMessage];

	//reset selected icon
	indexSelectedIcon = iconIndex;
	__block NSUInteger tempIndex = indexSelectedIcon;
	[self.iconsStackView.arrangedSubviews enumerateObjectsUsingBlock:^(__kindof UIView * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
		UIButton *button = (UIButton*)obj;
		if(idx == tempIndex) {
			button.alpha = 1.0f;
		} else {
			button.alpha = alphaDeselectedIcon;
		}
	}];

	//reset folder icon
	UIImage *icon = [UIImage imageNamed:[NSString stringWithFormat: @"%lu.png", (unsigned long)indexSelectedIcon]];
	[self.iconView setImage:icon];
}


- (void)updateErrorLabelMessage:(NSString*)message {
	self.errorLabel.text = message;
	inputTextError = YES;
	[self.delegate listEditingCellNeedsReload:self];
}


- (void)clearErrorLabelMessage {
	self.errorLabel.text = @"";
	inputTextError = NO;
	[self.delegate listEditingCellNeedsReload:self];
}


#pragma mark - UITextFieldDelegate
- (void)textFieldDidBeginEditing:(UITextField *)textField {
}


- (BOOL)textFieldShouldReturn:(UITextField *)textField {
	if(textField == self.textField) {
		[self validateAndProcessInput];
	}
	return YES;
}


- (BOOL)textField:(UITextField *)textField shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)replacementText {
	if(textField == self.textField) {
		NSInteger remainingChars = FOLDER_NAME_MAX_LENGTH-(textField.text.length-range.length+replacementText.length);
		if(remainingChars>=0) {
			if(remainingChars == 0) {
				NSString *message = [NSString stringWithFormat:@"Maximum length (%d chars) reached.", FOLDER_NAME_MAX_LENGTH];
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
			NSString *message = [NSString stringWithFormat:@"Maximum length (%d chars) reached.", FOLDER_NAME_MAX_LENGTH];
			[self updateErrorLabelMessage:message];
		}
		return (remainingChars>=0);
	}
	return YES;
}


#pragma mark - Input Accessory Events
- (IBAction)handleFolderIconSelection:(id)sender {
	indexSelectedIcon = 0;
	[self.iconsStackView.arrangedSubviews enumerateObjectsUsingBlock:^(__kindof UIView * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
		UIButton *button = (UIButton*)obj;
		if(button == sender) {
			indexSelectedIcon = idx;
			UIImage *icon = [UIImage imageNamed:[NSString stringWithFormat: @"%lu.png", (unsigned long)idx]];
			dispatch_async(dispatch_get_main_queue(), ^{
				[self.iconView setImage:icon];
				[button setAlpha:1.0f];
			});
		} else {
			[button setAlpha:alphaDeselectedIcon];
		}
	}];
}


#pragma mark - Input Accessory Events
- (void)handleCancelAction:(id)sender {
	[self.textField resignFirstResponder];
	if(self.delegate) {
		[self.delegate listEditingCellDidCancel:self];
	}
}


- (void)handleSaveAction:(id)sender {
	[self validateAndProcessInput];
}


#pragma mark - Save Folder
- (void)validateAndProcessInput {
	NSString *message = nil;
	if([self.delegate listEditingCell:self canCreateListWithName:self.textField.text validtionMessage:&message]) {
		if(self.textField.isFirstResponder) {
			[self.textField resignFirstResponder];
		}
		if(self.delegate) {
			if(editingFolder) {
				[self.delegate listEditingCell:self didUpdateListName:self.textField.text iconIndex:indexSelectedIcon];
			} else {
				[self.delegate listEditingCell:self didInputListName:self.textField.text iconIndex:indexSelectedIcon];
			}
		}
	} else if(message) {
		[self updateErrorLabelMessage:message];
	}
}

#pragma mark - Theme Change
- (void) themeChanged:(NSNotification*)notification {
	dispatch_async(dispatch_get_main_queue(), ^{
		UIColor *themeColor = [ThemeManager sharedManager].themeColor;
		[self.textField.inputAccessoryView setBackgroundColor:themeColor];
		[self.contentView setBackgroundColor:[themeColor colorWithAlphaComponent:0.1f]];
	});
}


@end
