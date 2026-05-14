<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class ArchiveRecord extends Model
{
    use HasFactory;

    protected $fillable = [
        'record_type',
        'record_id',
        'title',
        'archived_data',
        'final_status',
        'archived_by',
        'reason',
        'archived_at',
        'restored_by',
        'restored_at',
        'is_restored',
    ];

    protected $casts = [
        'archived_at' => 'datetime',
        'restored_at' => 'datetime',
        'archived_data' => 'array',
        'is_restored' => 'boolean',
    ];

    public function archivedBy()
    {
        return $this->belongsTo(User::class, 'archived_by');
    }

    public function restoredBy()
    {
        return $this->belongsTo(User::class, 'restored_by');
    }
}
