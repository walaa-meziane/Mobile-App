from django.contrib import admin
from django.urls import path

from core.views import (
    home,
    register,
    activate,
    get_profile,
    update_profile,
    start_session,
    log_water,
    get_current_session,
    analyze_body_hydration,
    body_dashboard,
    body_history,
    analyze_skin,
    final_status
)

from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView


urlpatterns = [
    path('admin/', admin.site.urls),
    path('', home),

    # JWT
    path('api/token/', TokenObtainPairView.as_view()),
    path('api/token/refresh/', TokenRefreshView.as_view()),

    # Register
    path('api/register/', register),

    # Activation
    path('activate/<uidb64>/<token>/', activate),

    # Profile
    path('api/profile/', get_profile),
    path('api/profile/update/', update_profile),

    # Hydration
    path('api/hydration/start/', start_session),
    path('api/hydration/log/', log_water),
    path('api/hydration/current/', get_current_session),

    # Body Hydration System (Graduation Project)
    path('api/body/analyze/', analyze_body_hydration, name='body-analyze'),
    path('api/body/dashboard/', body_dashboard, name='body-dashboard'),
    path('api/body/history/', body_history, name='body-history'),

    # Skin Hydration System
    path('api/skin/analyze/', analyze_skin, name='skin-analyze'),

    path('api/final-status/', final_status),



]


