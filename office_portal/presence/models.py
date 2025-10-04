from django.db import models
from django.contrib.auth.models import User

class Presence(models.Model):
    STATUS_IN_OFFICE = 'in_office'
    STATUS_REMOTE = 'remote'
    STATUS_OUT = 'out'
    STATUS_CHOICES = [
        (STATUS_IN_OFFICE, '在席'),
        (STATUS_REMOTE, 'テレワーク'),
        (STATUS_OUT, '不在'),
    ]

    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name='presence')
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default=STATUS_OUT)
    note = models.CharField(max_length=200, blank=True)  # optional location / message
    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return f"{self.user.username}: {self.get_status_display()}"

class PresenceChangeLog(models.Model):
    user = models.ForeignKey(User, on_delete=models.CASCADE)
    previous_status = models.CharField(max_length=20, blank=True)
    new_status = models.CharField(max_length=20)
    note = models.CharField(max_length=200, blank=True)
    ip_address = models.GenericIPAddressField(null=True, blank=True)
    timestamp = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"{self.user.username} {self.previous_status} -> {self.new_status} @ {self.timestamp}" 

