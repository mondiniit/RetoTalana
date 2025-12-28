"""
Configuración de URLs para el proyecto retotalana.
"""
from django.contrib import admin
from django.urls import path, include

urlpatterns = [
    path('admin/', admin.site.urls),
    path('', include('retotalana.core.urls')),
    path('health/', include('retotalana.core.urls')),
]

