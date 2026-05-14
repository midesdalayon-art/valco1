<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Setting extends Model
{
    use HasFactory;

    protected $fillable = [
        'cafe_name',
        'logo_url',
        'contact_phone',
        'contact_email',
        'address',
        'business_hours',
        'delivery_fee',
        'our_story_title',
        'our_story_label',
        'our_story_description_1',
        'our_story_description_2',
        'our_story_image_path',
        'our_story_image_alt_text',
        'notification_sound_source',
        'notification_sound_preset',
        'notification_sound_url',
        'notification_sound_path',
        'updated_by',
    ];

    protected $casts = [
        'business_hours' => 'array',
        'delivery_fee' => 'decimal:2',
    ];

    public function updatedBy()
    {
        return $this->belongsTo(User::class, 'updated_by');
    }
}
