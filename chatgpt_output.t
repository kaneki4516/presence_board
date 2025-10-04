# Django Presence Board
# Project layout provided below. Save files into a Django project named "presence_project" and an app named "presence".
# Requirements (requirements.txt):
# Django>=4.2
# djangorestframework (optional)

# ---------------------------
# File: manage.py
# ---------------------------
#!/usr/bin/env python
import os
import sys

if __name__ == '__main__':
    os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'presence_project.settings')
    try:
        from django.core.management import execute_from_command_line
    except ImportError as exc:
        raise
    execute_from_command_line(sys.argv)

# ---------------------------
# File: presence_project/settings.py
# ---------------------------
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent
SECRET_KEY = 'replace-me-in-production'
DEBUG = True
ALLOWED_HOSTS = []

INSTALLED_APPS = [
    'django.contrib.admin',
    'django.contrib.auth',
    'django.contrib.contenttypes',
    'django.contrib.sessions',
    'django.contrib.messages',
    'django.contrib.staticfiles',
    'presence',
]
MIDDLEWARE = [
    'django.middleware.security.SecurityMiddleware',
    'django.contrib.sessions.middleware.SessionMiddleware',
    'django.middleware.common.CommonMiddleware',
    'django.middleware.csrf.CsrfViewMiddleware',
    'django.contrib.auth.middleware.AuthenticationMiddleware',
    'django.contrib.messages.middleware.MessageMiddleware',
    'django.middleware.clickjacking.XFrameOptionsMiddleware',
]
ROOT_URLCONF = 'presence_project.urls'
TEMPLATES = [
    {
        'BACKEND': 'django.template.backends.django.DjangoTemplates',
        'DIRS': [BASE_DIR / 'templates'],
        'APP_DIRS': True,
        'OPTIONS': {'context_processors': [
            'django.template.context_processors.debug',
            'django.template.context_processors.request',
            'django.contrib.auth.context_processors.auth',
            'django.contrib.messages.context_processors.messages',
        ]},
    },
]
WSGI_APPLICATION = 'presence_project.wsgi.application'
DATABASES = {
    'default': {
        'ENGINE': 'django.db.backends.sqlite3',
        'NAME': BASE_DIR / 'db.sqlite3',
    }
}
AUTH_PASSWORD_VALIDATORS = []
LANGUAGE_CODE = 'ja'
TIME_ZONE = 'Asia/Tokyo'
USE_I18N = True
USE_TZ = True
STATIC_URL = '/static/'
DEFAULT_AUTO_FIELD = 'django.db.models.BigAutoField'

# ---------------------------
# File: presence_project/urls.py
# ---------------------------
from django.contrib import admin
from django.urls import path, include

urlpatterns = [
    path('admin/', admin.site.urls),
    path('', include('presence.urls')),
]

# ---------------------------
# File: presence/models.py
# ---------------------------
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

# ---------------------------
# File: presence/admin.py
# ---------------------------
from django.contrib import admin
from .models import Presence, PresenceChangeLog

@admin.register(Presence)
class PresenceAdmin(admin.ModelAdmin):
    list_display = ('user', 'status', 'note', 'updated_at')

@admin.register(PresenceChangeLog)
class PresenceChangeLogAdmin(admin.ModelAdmin):
    list_display = ('user', 'previous_status', 'new_status', 'timestamp', 'ip_address')
    list_filter = ('new_status', 'timestamp')

# ---------------------------
# File: presence/forms.py
# ---------------------------
from django import forms
from .models import Presence

class PresenceForm(forms.ModelForm):
    class Meta:
        model = Presence
        fields = ['status', 'note']
        widgets = {
            'note': forms.TextInput(attrs={'placeholder': '会議室A、ランチ、午後出社予定 など'})
        }

# ---------------------------
# File: presence/views.py
# ---------------------------
from django.shortcuts import render, redirect, get_object_or_404
from django.contrib.auth.decorators import login_required
from django.contrib.auth import login, authenticate
from django.contrib.auth.forms import AuthenticationForm
from django.urls import reverse
from .models import Presence, PresenceChangeLog
from .forms import PresenceForm

def index(request):
    # show all users and their presence
    presences = Presence.objects.select_related('user').order_by('user__username')
    return render(request, 'presence/index.html', {'presences': presences})

@login_required
def my_status(request):
    presence, _ = Presence.objects.get_or_create(user=request.user)
    if request.method == 'POST':
        form = PresenceForm(request.POST, instance=presence)
        if form.is_valid():
            previous = presence.status
            obj = form.save()
            # log change
            PresenceChangeLog.objects.create(
                user=request.user,
                previous_status=previous,
                new_status=obj.status,
                note=obj.note,
                ip_address=get_client_ip(request)
            )
            return redirect(reverse('index'))
    else:
        form = PresenceForm(instance=presence)
    return render(request, 'presence/change_status.html', {'form': form})

def get_client_ip(request):
    x_forwarded = request.META.get('HTTP_X_FORWARDED_FOR')
    if x_forwarded:
        ip = x_forwarded.split(',')[0]
    else:
        ip = request.META.get('REMOTE_ADDR')
    return ip

def simple_login(request):
    if request.method == 'POST':
        form = AuthenticationForm(request, data=request.POST)
        if form.is_valid():
            user = form.get_user()
            login(request, user)
            return redirect('index')
    else:
        form = AuthenticationForm()
    return render(request, 'presence/login.html', {'form': form})

# ---------------------------
# File: presence/urls.py
# ---------------------------
from django.urls import path
from . import views

urlpatterns = [
    path('', views.index, name='index'),
    path('my/', views.my_status, name='my_status'),
    path('login/', views.simple_login, name='login'),
]

# ---------------------------
# File: presence/templates/presence/index.html
# ---------------------------
"""
{% extends 'base.html' %}
{% block content %}
<h1>行先表示ボード</h1>
<p><a href="{% url 'my_status' %}">自分のステータスを変更</a> | {% if user.is_authenticated %}{{ user.username }}でログイン中{% else %}<a href="{% url 'login' %}">ログイン</a>{% endif %}</p>
<table border="1" cellpadding="6">
  <tr><th>ユーザー</th><th>状態</th><th>メモ</th><th>更新</th></tr>
  {% for p in presences %}
  <tr>
    <td>{{ p.user.get_full_name|default:p.user.username }}</td>
    <td>{{ p.get_status_display }}</td>
    <td>{{ p.note }}</td>
    <td>{{ p.updated_at|date:'Y-m-d H:i' }}</td>
  </tr>
  {% empty %}
  <tr><td colspan="4">まだ誰もステータスを設定していません</td></tr>
  {% endfor %}
</table>
{% endblock %}
"""

# ---------------------------
# File: presence/templates/presence/change_status.html
# ---------------------------
"""
{% extends 'base.html' %}
{% block content %}
<h1>自分のステータスを変更</h1>
<form method="post">{% csrf_token %}
  {{ form.as_p }}
  <button type="submit">保存</button>
</form>
<p><a href="{% url 'index' %}">戻る</a></p>
{% endblock %}
"""

# ---------------------------
# File: presence/templates/presence/login.html
# ---------------------------
"""
{% extends 'base.html' %}
{% block content %}
<h1>ログイン</h1>
<form method="post">{% csrf_token %}
  {{ form.as_p }}
  <button type="submit">ログイン</button>
</form>
{% endblock %}
"""

# ---------------------------
# File: templates/base.html
# ---------------------------
"""
<!doctype html>
<html lang="ja">
<head>
<meta charset="utf-8">
<title>行先表示ボード</title>
</head>
<body>
  {% if messages %}
    <ul class="messages">{% for m in messages %}<li>{{ m }}</li>{% endfor %}</ul>
  {% endif %}
  {% block content %}{% endblock %}
</body>
</html>
"""

# ---------------------------
# Usage / README (quick)
# ---------------------------
# 1) create a virtualenv and pip install -r requirements.txt
# 2) django-admin startproject presence_project .
# 3) python manage.py startapp presence
# 4) copy the files above into the appropriate locations.
# 5) python manage.py makemigrations
# 6) python manage.py migrate
# 7) python manage.py createsuperuser
# 8) python manage.py runserver

# Notes and possible enhancements:
# - Add real-time updates via polling or WebSockets (Django Channels) so the board updates without reload.
# - Add an API (DRF) so mobile apps or a small Electron kiosk can update status.
# - Restrict visibility by department or group if you don't want everyone to see everyone.
# - Add periodic heartbeat checks or last-seen timestamps to detect inactive users.
# - Audit logs are stored in PresenceChangeLog; consider exporting or archiving them.

# End of file
