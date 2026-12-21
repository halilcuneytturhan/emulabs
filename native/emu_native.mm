// EmuLabs iPhone eklentisi: paylaşma penceresi, App Store puanı, "canların doldu" bildirimi, Game Center.
// scripts/native.gd kullanır. Codemagic, Godot başlıklarıyla derler (codemagic.yaml).
#import <Foundation/Foundation.h>
#import <GameKit/GameKit.h>
#import <StoreKit/StoreKit.h>
#import <UIKit/UIKit.h>
#import <UserNotifications/UserNotifications.h>

#include "core/config/engine.h"
#include "core/object/class_db.h"
#include "core/object/object.h"

static NSString *const kHearts = @"emulabs.hearts";

static NSString *to_ns(const String &s) {
	return [NSString stringWithUTF8String:s.utf8().get_data()];
}

static UIWindowScene *active_scene() {
	for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
		if ([s isKindOfClass:[UIWindowScene class]] && s.activationState == UISceneActivationStateForegroundActive) {
			return (UIWindowScene *)s;
		}
	}
	return nil;
}

static UIViewController *top_controller() {
	UIWindowScene *scene = active_scene();
	UIWindow *win = scene.windows.firstObject;
	for (UIWindow *w in scene.windows) {
		if (w.isKeyWindow) {
			win = w;
		}
	}
	UIViewController *c = win.rootViewController;
	while (c.presentedViewController) {
		c = c.presentedViewController;
	}
	return c;
}

// ---- Game Center (hepsi ana iş parçacığında)
static UIViewController *gc_login = nil; // Apple'ın giriş penceresi; yalnız düğmeye basınca gösterilir
static BOOL gc_want = NO; // giriş bitince tabloları aç
static NSMutableDictionary<NSString *, NSNumber *> *gc_wait = nil; // girişten önce gelen skorlar

@interface EmuGameCenter : NSObject <GKGameCenterControllerDelegate>
@end

@implementation EmuGameCenter
- (void)gameCenterViewControllerDidFinish:(GKGameCenterViewController *)c {
	[c dismissViewControllerAnimated:YES completion:nil];
}
@end

static EmuGameCenter *gc_delegate = nil;

static void gc_send(NSString *board, NSInteger value) {
	[GKLeaderboard submitScore:value
					   context:0
						player:GKLocalPlayer.localPlayer
				leaderboardIDs:@[ board ]
			 completionHandler:^(NSError *error) {
				 if (error) {
					 NSLog(@"EmuNative Game Center: %@", error.localizedDescription);
				 }
			 }];
}

static void gc_show() {
	UIViewController *top = top_controller();
	if (!top) {
		return;
	}
	if (!gc_delegate) {
		gc_delegate = [[EmuGameCenter alloc] init];
	}
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
	GKGameCenterViewController *c = [[GKGameCenterViewController alloc] initWithState:GKGameCenterViewControllerStateLeaderboards];
#pragma clang diagnostic pop
	c.gameCenterDelegate = gc_delegate;
	[top presentViewController:c animated:YES completion:nil];
}

class EmuNative : public Object {
	GDCLASS(EmuNative, Object);

	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("share", "text"), &EmuNative::share);
		ClassDB::bind_method(D_METHOD("review"), &EmuNative::review);
		ClassDB::bind_method(D_METHOD("ask_notify"), &EmuNative::ask_notify);
		ClassDB::bind_method(D_METHOD("notify_in", "secs", "title", "body"), &EmuNative::notify_in);
		ClassDB::bind_method(D_METHOD("cancel_notify"), &EmuNative::cancel_notify);
		ClassDB::bind_method(D_METHOD("gc_start"), &EmuNative::gc_start);
		ClassDB::bind_method(D_METHOD("gc_score", "board", "value"), &EmuNative::gc_score);
		ClassDB::bind_method(D_METHOD("gc_open"), &EmuNative::gc_open);
		ADD_SIGNAL(MethodInfo("notify_answer", PropertyInfo(Variant::BOOL, "granted")));
	}

public:
	void share(String p_text) {
		NSString *text = to_ns(p_text);
		dispatch_async(dispatch_get_main_queue(), ^{
			UIViewController *top = top_controller();
			if (!top) {
				return;
			}
			UIActivityViewController *a = [[UIActivityViewController alloc] initWithActivityItems:@[ text ] applicationActivities:nil];
			a.popoverPresentationController.sourceView = top.view;
			[top presentViewController:a animated:YES completion:nil];
		});
	}

	void review() {
		dispatch_async(dispatch_get_main_queue(), ^{
			UIWindowScene *scene = active_scene();
			if (scene) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
				[SKStoreReviewController requestReviewInScene:scene];
#pragma clang diagnostic pop
			}
		});
	}

	void ask_notify() {
		[UNUserNotificationCenter.currentNotificationCenter
				requestAuthorizationWithOptions:(UNAuthorizationOptionAlert | UNAuthorizationOptionSound)
							  completionHandler:^(BOOL granted, NSError *error) {
								  dispatch_async(dispatch_get_main_queue(), ^{
									  this->emit_signal("notify_answer", (bool)granted);
								  });
							  }];
	}

	void notify_in(double p_secs, String p_title, String p_body) {
		UNMutableNotificationContent *c = [[UNMutableNotificationContent alloc] init];
		c.title = to_ns(p_title);
		c.body = to_ns(p_body);
		c.sound = UNNotificationSound.defaultSound;
		UNTimeIntervalNotificationTrigger *t = [UNTimeIntervalNotificationTrigger triggerWithTimeInterval:(p_secs > 1.0 ? p_secs : 1.0) repeats:NO];
		// Aynı kimlik: yenisi eskisinin yerine geçer, bildirim birikmez.
		[UNUserNotificationCenter.currentNotificationCenter
				addNotificationRequest:[UNNotificationRequest requestWithIdentifier:kHearts content:c trigger:t]
				 withCompletionHandler:nil];
	}

	void cancel_notify() {
		UNUserNotificationCenter *n = UNUserNotificationCenter.currentNotificationCenter;
		[n removePendingNotificationRequestsWithIdentifiers:@[ kHearts ]];
		[n removeDeliveredNotificationsWithIdentifiers:@[ kHearts ]];
	}

	void gc_start() {
		GKLocalPlayer.localPlayer.authenticateHandler = ^(UIViewController *vc, NSError *error) {
			dispatch_async(dispatch_get_main_queue(), ^{
				gc_login = vc;
				if (GKLocalPlayer.localPlayer.isAuthenticated) {
					for (NSString *board in gc_wait) {
						gc_send(board, gc_wait[board].integerValue);
					}
					gc_wait = nil;
					if (gc_want) {
						gc_show();
					}
				}
				if (!vc) {
					gc_want = NO;
				}
			});
		};
	}

	void gc_score(String p_board, int p_value) {
		NSString *board = to_ns(p_board);
		NSInteger value = p_value;
		dispatch_async(dispatch_get_main_queue(), ^{
			if (GKLocalPlayer.localPlayer.isAuthenticated) {
				gc_send(board, value);
				return;
			}
			if (!gc_wait) {
				gc_wait = [NSMutableDictionary dictionary];
			}
			gc_wait[board] = @(value);
		});
	}

	// Tablolar ya da giriş penceresi açılacaksa true; oyuncu girişi kapatmışsa false.
	bool gc_open() {
		if (GKLocalPlayer.localPlayer.isAuthenticated) {
			dispatch_async(dispatch_get_main_queue(), ^{
				gc_show();
			});
			return true;
		}
		if (!gc_login) {
			return false;
		}
		dispatch_async(dispatch_get_main_queue(), ^{
			gc_want = YES;
			[top_controller() presentViewController:gc_login animated:YES completion:nil];
		});
		return true;
	}
};

static EmuNative *plugin = nullptr;

void emu_native_init() {
	plugin = memnew(EmuNative);
	Engine::get_singleton()->add_singleton(Engine::Singleton("EmuNative", plugin));
}

void emu_native_deinit() {
	if (plugin) {
		memdelete(plugin);
		plugin = nullptr;
	}
}
