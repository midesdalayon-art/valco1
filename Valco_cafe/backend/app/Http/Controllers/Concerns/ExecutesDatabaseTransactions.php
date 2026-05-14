<?php

namespace App\Http\Controllers\Concerns;

use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Throwable;

trait ExecutesDatabaseTransactions
{
    protected function runDatabaseTransaction(callable $callback, string $failureMessage)
    {
        try {
            return DB::transaction($callback);
        } catch (HttpResponseException|AuthorizationException|ValidationException $exception) {
            throw $exception;
        } catch (Throwable $exception) {
            report($exception);

            abort(response()->json([
                'message' => $failureMessage,
            ], 500));
        }
    }
}
