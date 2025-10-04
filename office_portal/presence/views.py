from django.shortcuts import render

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
