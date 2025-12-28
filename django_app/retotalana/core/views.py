from django.http import JsonResponse
from django.db import connection
from django.views.decorators.http import require_http_methods


def health_check(request):
    """Endpoint de health check para load balancer y monitoreo"""
    try:
        # Verificar conexión a base de datos
        with connection.cursor() as cursor:
            cursor.execute("SELECT 1")
            db_status = "ok"
    except Exception:
        db_status = "error"
    
    status_code = 200 if db_status == "ok" else 503
    
    return JsonResponse({
        "status": "healthy" if db_status == "ok" else "unhealthy",
        "database": db_status,
    }, status=status_code)


def home(request):
    """Página de inicio"""
    return JsonResponse({
        "message": "Welcome to Reto Talana API",
        "status": "running",
        "version": "1.0.0"
    })

