<?php

use App\Http\Controllers\Admin\CategoryController as AdminCategoryController;
use App\Http\Controllers\Admin\ArchiveController as AdminArchiveController;
use App\Http\Controllers\Admin\DashboardController as AdminDashboardController;
use App\Http\Controllers\Admin\KioskOrderController as AdminKioskOrderController;
use App\Http\Controllers\Admin\MenuController as AdminMenuController;
use App\Http\Controllers\Admin\OrderController as AdminOrderController;
use App\Http\Controllers\Admin\ReportController;
use App\Http\Controllers\Cashier\CashierController;
use App\Http\Controllers\DeliveryRiderController;
use App\Http\Controllers\Barista\BaristaController as WorkspaceBaristaController;
use App\Http\Controllers\Admin\SettingController as AdminSettingController;
use App\Http\Controllers\Admin\UserController as AdminUserController;
use App\Http\Controllers\API\AuthController;
use App\Http\Controllers\API\CartController;
use App\Http\Controllers\API\CategoryController;
use App\Http\Controllers\API\CustomerAccountController;
use App\Http\Controllers\API\GalleryController;
use App\Http\Controllers\API\MenuController;
use App\Http\Controllers\API\OrderController;
use App\Http\Controllers\PayMongoWebhookController;
use App\Http\Controllers\Rider\OrderController as RiderOrderController;
use App\Http\Controllers\Staff\QueueController;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

Route::get('/ping', function () {
    return response()->json(['message' => 'pong']);
});

Route::post('/auth/register', [AuthController::class, 'requestRegistrationOtp']);
Route::post('/auth/register/request-otp', [AuthController::class, 'requestRegistrationOtp']);
Route::post('/auth/register/verify-otp', [AuthController::class, 'verifyRegistrationOtp']);
Route::post('/auth/password-reset/request', [AuthController::class, 'requestPasswordResetCode']);
Route::post('/auth/password-reset/reset', [AuthController::class, 'resetPassword']);
Route::post('/auth/login', [AuthController::class, 'login']);
Route::post('/auth/google', [AuthController::class, 'googleLogin']);
Route::post('/auth/facebook', [AuthController::class, 'facebookLogin']);
Route::get('/menu', [MenuController::class, 'index']);
Route::get('/products', [MenuController::class, 'index']);
Route::get('/products/{menu}', [MenuController::class, 'show']);
Route::get('/gallery', [GalleryController::class, 'index']);
Route::get('/categories', [CategoryController::class, 'index']);
Route::get('/settings/our-story', [AdminSettingController::class, 'showOurStory']);
Route::post('/orders', [OrderController::class, 'store']);
Route::post('/webhooks/paymongo', [PayMongoWebhookController::class, 'handle']);

Route::get('/user', function (Request $request) {
    return $request->user()?->load('role');
})->middleware('auth:sanctum');

Route::middleware('auth:sanctum')->group(function () {
    Route::get('/auth/me', [AuthController::class, 'me']);
    Route::post('/auth/logout', [AuthController::class, 'logout']);
    Route::patch('/auth/profile', [AuthController::class, 'updateProfile']);
    Route::get('/cart', [CartController::class, 'index']);
    Route::post('/cart/add', [CartController::class, 'add']);
    Route::patch('/cart/{menuItemId}', [CartController::class, 'update']);
    Route::delete('/cart/{menuItemId}', [CartController::class, 'remove']);
    Route::post('/checkout', [CartController::class, 'checkout']);
    Route::get('/orders', [OrderController::class, 'history']);
    Route::get('/orders/{order}', [OrderController::class, 'show']);
    Route::prefix('customer')->group(function () {
        Route::get('/overview', [CustomerAccountController::class, 'overview']);
        Route::post('/quick-order', [CustomerAccountController::class, 'quickOrder']);
        Route::patch('/profile', [CustomerAccountController::class, 'updateProfile']);
        Route::patch('/password', [CustomerAccountController::class, 'changePassword']);
        Route::get('/active-orders', [CustomerAccountController::class, 'activeOrders']);
        Route::post('/orders/{order}/reorder', [CustomerAccountController::class, 'reorder']);
        Route::get('/addresses', [CustomerAccountController::class, 'addresses']);
        Route::post('/addresses', [CustomerAccountController::class, 'storeAddress']);
        Route::put('/addresses/{address}', [CustomerAccountController::class, 'updateAddress']);
        Route::delete('/addresses/{address}', [CustomerAccountController::class, 'deleteAddress']);
        Route::patch('/addresses/{address}/default', [CustomerAccountController::class, 'defaultAddress']);
        Route::get('/favorites', [CustomerAccountController::class, 'favorites']);
        Route::post('/favorites', [CustomerAccountController::class, 'storeFavorite']);
        Route::delete('/favorites/{favorite}', [CustomerAccountController::class, 'deleteFavorite']);
        Route::get('/rewards', [CustomerAccountController::class, 'rewards']);
        Route::post('/rewards/{reward}/redeem', [CustomerAccountController::class, 'redeemReward']);
        Route::get('/reviews', [CustomerAccountController::class, 'reviews']);
        Route::post('/reviews', [CustomerAccountController::class, 'storeReview']);
        Route::put('/reviews/{review}', [CustomerAccountController::class, 'updateReview']);
        Route::delete('/reviews/{review}', [CustomerAccountController::class, 'deleteReview']);
        Route::get('/notifications', [CustomerAccountController::class, 'notifications']);
        Route::patch('/notifications/{notification}/read', [CustomerAccountController::class, 'readNotification']);
        Route::patch('/notifications/read-all', [CustomerAccountController::class, 'readAllNotifications']);
        Route::delete('/notifications', [CustomerAccountController::class, 'clearNotifications']);
        Route::get('/preferences', [CustomerAccountController::class, 'preferences']);
        Route::put('/preferences', [CustomerAccountController::class, 'updatePreferences']);
        Route::post('/account-action', [CustomerAccountController::class, 'accountAction']);
    });
    Route::get('/orders/history', [OrderController::class, 'history']);
    Route::patch('/orders/{order}/confirm-delivery', [OrderController::class, 'confirmDelivered']);
    Route::patch('/orders/{order}/report-delivery-issue', [OrderController::class, 'reportDeliveryIssue']);
    Route::patch('/orders/{order}/status', [OrderController::class, 'updateStatus'])
        ->middleware('role:admin,cashier,barista');
    Route::patch('/orders/{order}/verify-payment', [OrderController::class, 'verifyPayment'])
        ->middleware('role:admin,cashier');
    Route::patch('/orders/{order}/delivery', [OrderController::class, 'updateDelivery'])
        ->middleware('role:admin,delivery_rider');
    Route::post('/orders/{order}/tracking', [OrderController::class, 'storeTracking'])
        ->middleware('role:admin,delivery_rider');

    Route::get('/staff/queue', [QueueController::class, 'index'])
        ->middleware('role:admin,barista,cashier,delivery_rider');

    Route::prefix('cashier')->middleware('role:admin,cashier')->group(function () {
        Route::get('/dashboard', [CashierController::class, 'dashboard']);
        Route::get('/orders', [CashierController::class, 'orders']);
        Route::get('/orders/{order}', [CashierController::class, 'show']);
        Route::patch('/orders/{order}/lock', [CashierController::class, 'lock']);
        Route::patch('/orders/{order}/unlock', [CashierController::class, 'unlock']);
        Route::get('/payments', [CashierController::class, 'payments']);
        Route::post('/orders', [CashierController::class, 'store']);
        Route::get('/receipts', [CashierController::class, 'receipts']);
        Route::get('/shift', [CashierController::class, 'shift']);
    });

    Route::prefix('rider')->middleware('role:admin,delivery_rider')->group(function () {
        Route::get('/orders/available', [RiderOrderController::class, 'available']);
        Route::get('/orders/mine', [RiderOrderController::class, 'mine']);
        Route::get('/orders/history', [RiderOrderController::class, 'history']);
        Route::patch('/availability', [RiderOrderController::class, 'updateAvailability']);
    });

    Route::prefix('delivery')->middleware('role:admin,delivery_rider')->group(function () {
        Route::get('/dashboard', [DeliveryRiderController::class, 'dashboard']);
        Route::get('/orders', [DeliveryRiderController::class, 'index']);
        Route::get('/orders/{order}', [DeliveryRiderController::class, 'show']);
        Route::patch('/orders/{order}/accept', [DeliveryRiderController::class, 'accept']);
        Route::patch('/orders/{order}/picked-up', [DeliveryRiderController::class, 'pickedUp']);
        Route::patch('/orders/{order}/on-the-way', [DeliveryRiderController::class, 'onTheWay']);
        Route::patch('/orders/{order}/delivered', [DeliveryRiderController::class, 'delivered']);
        Route::post('/orders/{order}/notes', [DeliveryRiderController::class, 'notes']);
    });

    Route::prefix('barista')->middleware('role:barista')->group(function () {
        Route::get('/dashboard', [WorkspaceBaristaController::class, 'dashboard']);
        Route::get('/queue', [WorkspaceBaristaController::class, 'queue']);
        Route::get('/settings/notifications', [WorkspaceBaristaController::class, 'notificationSettings']);
        Route::get('/orders/{id}', [WorkspaceBaristaController::class, 'showOrder']);
        Route::patch('/orders/{id}/status', [WorkspaceBaristaController::class, 'updateOrderStatus']);
        Route::patch('/items/{id}/ready', [WorkspaceBaristaController::class, 'markItemReady']);
    });

    Route::prefix('admin')->middleware('role:admin')->group(function () {
        Route::get('/dashboard', [AdminDashboardController::class, 'index']);
        Route::get('/archive', [AdminArchiveController::class, 'index']);
        Route::get('/categories', [AdminCategoryController::class, 'index']);
        Route::post('/categories', [AdminCategoryController::class, 'store']);
        Route::put('/categories/{category}', [AdminCategoryController::class, 'update']);
        Route::get('/menu', [AdminMenuController::class, 'index']);
        Route::get('/products', [AdminMenuController::class, 'index']);
        Route::get('/kiosk/orders', [AdminKioskOrderController::class, 'index']);
        Route::get('/kiosk/orders/{order}', [AdminKioskOrderController::class, 'show']);
        Route::patch('/kiosk/orders/{order}/status', [AdminKioskOrderController::class, 'updateStatus']);
        Route::patch('/kiosk/orders/{order}/cancel', [AdminKioskOrderController::class, 'cancelOrder']);
        Route::patch('/kiosk/orders/{order}/reverse-payment', [AdminKioskOrderController::class, 'reversePayment']);
        Route::patch('/kiosk/orders/{order}/void-transaction', [AdminKioskOrderController::class, 'voidTransaction']);
        Route::get('/orders', [AdminOrderController::class, 'index']);
        Route::get('/orders/{order}', [AdminOrderController::class, 'show']);
        Route::patch('/orders/{order}/status', [AdminOrderController::class, 'updateStatus']);
        Route::patch('/orders/{order}/cancel', [AdminOrderController::class, 'cancelOrder']);
        Route::patch('/orders/{order}/reverse-payment', [AdminOrderController::class, 'reversePayment']);
        Route::patch('/orders/{order}/void-transaction', [AdminOrderController::class, 'voidTransaction']);
        Route::get('/reports', [ReportController::class, 'index']);
        Route::get('/settings', [AdminSettingController::class, 'show']);
        Route::put('/settings', [AdminSettingController::class, 'update']);
        Route::post('/settings/workspace', [AdminSettingController::class, 'saveWorkspace']);
        Route::post('/settings/notification-sound', [AdminSettingController::class, 'uploadNotificationSound']);
        Route::post('/menu', [AdminMenuController::class, 'store']);
        Route::post('/products', [AdminMenuController::class, 'store']);
        Route::post('/menu/{menu}', [AdminMenuController::class, 'update']);
        Route::post('/products/{menu}', [AdminMenuController::class, 'update']);
        Route::put('/menu/{menu}', [AdminMenuController::class, 'update']);
        Route::patch('/products/{menu}', [AdminMenuController::class, 'update']);
        Route::delete('/menu/{menu}', [AdminMenuController::class, 'destroy']);
        Route::delete('/products/{menu}', [AdminMenuController::class, 'destroy']);
        Route::patch('/menu/{menu}/availability', [AdminMenuController::class, 'updateAvailability']);
        Route::patch('/products/{menu}/availability', [AdminMenuController::class, 'updateAvailability']);
        Route::patch('/menu/{menu}/visibility', [AdminMenuController::class, 'updateVisibility']);
        Route::patch('/products/{menu}/visibility', [AdminMenuController::class, 'updateVisibility']);
        Route::patch('/archive/menu/{menu}/restore', [AdminArchiveController::class, 'restoreMenuItem']);
        Route::patch('/archive/products/{menu}/restore', [AdminArchiveController::class, 'restoreMenuItem']);
        Route::get('/users', [AdminUserController::class, 'index']);
        Route::post('/users', [AdminUserController::class, 'store']);
        Route::put('/users/{user}', [AdminUserController::class, 'update']);
        Route::patch('/users/{user}/status', [AdminUserController::class, 'updateStatus']);
        Route::patch('/users/{user}/archive', [AdminUserController::class, 'archive']);
        Route::patch('/archive/users/{user}/restore', [AdminArchiveController::class, 'restoreStaff']);
        Route::get('/staff', [AdminUserController::class, 'index']);
        Route::post('/staff', [AdminUserController::class, 'store']);
        Route::put('/staff/{user}', [AdminUserController::class, 'update']);
        Route::patch('/staff/{user}/status', [AdminUserController::class, 'updateStatus']);
        Route::patch('/archive/staff/{user}/restore', [AdminArchiveController::class, 'restoreStaff']);
    });

    Route::middleware('role:admin')->group(function () {
        Route::match(['put', 'post'], '/settings/our-story', [AdminSettingController::class, 'updateOurStory']);
    });
});
