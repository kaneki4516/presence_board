from django.urls import path
from . import views

urlpatterns = [
    path('', views.index, name='index'),
    path('my/', views.my_status, name='my_status'),
    path('login/', views.simple_login, name='login'),
]
