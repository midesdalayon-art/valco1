<?php

namespace App\Http\Controllers\API;

use App\Http\Controllers\Auth\AuthController as BaseAuthController;

/**
 * Mobile API entry point for authentication.
 *
 * This adapter reuses the existing auth rules so the web and mobile clients
 * continue to share the same backend behavior.
 */
class AuthController extends BaseAuthController
{
}
