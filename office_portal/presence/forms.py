from django import forms
from .models import Presence

class PresenceForm(forms.ModelForm):
    class Meta:
        model = Presence
        fields = ['status', 'note']
        widgets = {
            'note': forms.TextInput(attrs={'placeholder': '会議室A、ランチ、午後出社予定 など'})
        }
