from django.contrib import admin
from .models import Presence, PresenceChangeLog

@admin.register(Presence)
class PresenceAdmin(admin.ModelAdmin):
    list_display = ('user', 'status', 'note', 'updated_at')

@admin.register(PresenceChangeLog)
class PresenceChangeLogAdmin(admin.ModelAdmin):
    list_display = ('user', 'previous_status', 'new_status', 'timestamp', 'ip_address')
    list_filter = ('new_status', 'timestamp')
