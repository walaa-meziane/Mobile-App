from django.http import HttpResponse
from django.utils import timezone

from rest_framework.decorators import api_view, permission_classes
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated

from .models import (
    UserProfile, HydrationSession, WaterLog,
    BodyHydrationRecord, SkinHydrationRecord, FinalHydrationRecord
)
from .serializers import (
    RegisterSerializer, UserProfileSerializer,
    HydrationSessionSerializer, WaterLogSerializer,
    BodyHydrationInputSerializer, BodyHydrationRecordSerializer,
    SkinHydrationInputSerializer, SkinHydrationRecordSerializer,
    FinalHydrationRecordSerializer
)
from .utils import (
    calculate_water_goal, predict_hydration,
    predict_skin_hydration, final_hydration_status, get_advice
)


def home(request):
    return HttpResponse("API is running 🚀")


# ======================================================
# AUTH
# ======================================================
@api_view(['POST'])
def register(request):
    serializer = RegisterSerializer(data=request.data)
    if serializer.is_valid():
        serializer.save()
        return Response({"message": "Account created successfully"}, status=201)
    return Response(serializer.errors, status=400)


# ======================================================
# PROFILE
# ======================================================
@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_profile(request):
    profile, _ = UserProfile.objects.get_or_create(user=request.user)
    return Response(UserProfileSerializer(profile).data)


@api_view(['PUT'])
@permission_classes([IsAuthenticated])
def update_profile(request):
    profile, _ = UserProfile.objects.get_or_create(user=request.user)
    serializer = UserProfileSerializer(profile, data=request.data, partial=True)
    if serializer.is_valid():
        serializer.save()
        return Response({"message": "Profile updated successfully"})
    return Response(serializer.errors, status=400)


# ======================================================
# HYDRATION SESSION
# ======================================================
@api_view(['POST'])
@permission_classes([IsAuthenticated])
def start_session(request):
    if HydrationSession.objects.filter(user=request.user, is_active=True).exists():
        return Response({"error": "You already have an active session"}, status=400)

    activity = request.data.get("activity_level")
    if not activity:
        return Response({"error": "activity_level is required"}, status=400)

    session = HydrationSession.objects.create(user=request.user, activity_level=activity)
    return Response({"message": "Session started", "session_id": session.id}, status=201)


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def end_session(request):
    session = HydrationSession.objects.filter(user=request.user, is_active=True).first()
    if not session:
        return Response({"error": "No active session found"}, status=400)

    total = sum(log.amount for log in session.logs.all())
    session.is_active = False
    session.end_time = timezone.now()
    session.total_consumed = total
    session.save()

    return Response({"message": "Session ended", "total_consumed_ml": total})


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def log_water(request):
    session = HydrationSession.objects.filter(user=request.user, is_active=True).first()
    if not session:
        return Response({"error": "No active session found"}, status=400)

    serializer = WaterLogSerializer(data=request.data)
    if serializer.is_valid():
        WaterLog.objects.create(session=session, amount=serializer.validated_data['amount'])
        return Response({"message": "Water logged successfully"}, status=201)
    return Response(serializer.errors, status=400)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_current_session(request):
    session = HydrationSession.objects.filter(user=request.user, is_active=True).first()
    if not session:
        return Response({"error": "No active session found"}, status=400)
    return Response(HydrationSessionSerializer(session).data)


# ======================================================
# BODY AI
# ======================================================
@api_view(['POST'])
@permission_classes([IsAuthenticated])
def analyze_body_hydration(request):
    profile, _ = UserProfile.objects.get_or_create(user=request.user)

    if profile.age is None or profile.weight is None or profile.gender is None:
        return Response({"error": "Please complete your profile first (age, weight, gender)"}, status=400)

    serializer = BodyHydrationInputSerializer(data=request.data)
    if not serializer.is_valid():
        return Response(serializer.errors, status=400)

    data             = serializer.validated_data
    physical_activity = data['physical_activity']
    water_consumed   = data['water_consumed_today']
    weather          = data['weather']

    recommended_goal = calculate_water_goal(
        weight=profile.weight,
        age=profile.age,
        gender=profile.gender,
        activity=physical_activity,
        weather=weather
    )

    predicted_level = predict_hydration(
        age=profile.age,
        weight=profile.weight,
        gender=profile.gender,
        activity=physical_activity,
        weather=weather,
        water_consumed_liters=water_consumed / 1000
    )

    remaining = max(recommended_goal - water_consumed, 0)

    record = BodyHydrationRecord.objects.create(
        user=request.user,
        physical_activity=physical_activity,
        water_consumed_today=water_consumed,
        weather=weather,
        recommended_water_goal_ml=recommended_goal,
        remaining_water_ml=remaining,
        predicted_hydration_level=predicted_level
    )

    return Response({
        "record_id":                record.id,
        "predicted_hydration_level": predicted_level,
        "recommended_water_goal_ml": recommended_goal,
        "water_consumed_today_ml":   water_consumed,
        "remaining_water_ml":        remaining
    }, status=201)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def body_dashboard(request):
    profile, _ = UserProfile.objects.get_or_create(user=request.user)
    latest = BodyHydrationRecord.objects.filter(user=request.user).first()
    return Response({
        "profile":       UserProfileSerializer(profile).data,
        "latest_record": BodyHydrationRecordSerializer(latest).data if latest else None
    })


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def body_history(request):
    records = BodyHydrationRecord.objects.filter(user=request.user)
    return Response(BodyHydrationRecordSerializer(records, many=True).data)


# ======================================================
# SKIN AI
# ======================================================
@api_view(['POST'])
@permission_classes([IsAuthenticated])
def analyze_skin(request):
    serializer = SkinHydrationInputSerializer(data=request.data)
    if not serializer.is_valid():
        return Response(serializer.errors, status=400)

    data = serializer.validated_data

    result = predict_skin_hydration(
        electrical_capacitance = data['Electrical_Capacitance'],
        skin_temperature       = data['Skin_Temperature'],
        skin_conductance       = data['Skin_Conductance'],
        ambient_humidity       = data['Ambient_Humidity'],
        ambient_temperature    = data['Ambient_Temperature'],
        time_of_day            = data['Time_of_Day']
    )

    record = SkinHydrationRecord.objects.create(
        user=request.user,
        electrical_capacitance = data['Electrical_Capacitance'],
        skin_temperature       = data['Skin_Temperature'],
        skin_conductance       = data['Skin_Conductance'],
        ambient_humidity       = data['Ambient_Humidity'],
        ambient_temperature    = data['Ambient_Temperature'],
        time_of_day            = data['Time_of_Day'],
        predicted_hydration_level = result
    )

    return Response({"record_id": record.id, "skin_status": result}, status=201)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def skin_history(request):
    records = SkinHydrationRecord.objects.filter(user=request.user)
    return Response(SkinHydrationRecordSerializer(records, many=True).data)


# ======================================================
# FINAL (Body + Skin)
# ======================================================
@api_view(['POST'])
@permission_classes([IsAuthenticated])
def final_status(request):
    profile, _ = UserProfile.objects.get_or_create(user=request.user)

    if profile.age is None or profile.weight is None or profile.gender is None:
        return Response({"error": "Please complete your profile first"}, status=400)

    body_serializer = BodyHydrationInputSerializer(data=request.data)
    if not body_serializer.is_valid():
        return Response(body_serializer.errors, status=400)

    skin_serializer = SkinHydrationInputSerializer(data=request.data)
    if not skin_serializer.is_valid():
        return Response(skin_serializer.errors, status=400)

    body_data = body_serializer.validated_data
    skin_data = skin_serializer.validated_data

    recommended_goal = calculate_water_goal(
        weight=profile.weight,
        age=profile.age,
        gender=profile.gender,
        activity=body_data['physical_activity'],
        weather=body_data['weather']
    )

    body_status = predict_hydration(
        age=profile.age,
        weight=profile.weight,
        gender=profile.gender,
        activity=body_data['physical_activity'],
        weather=body_data['weather'],
        water_consumed_liters=body_data['water_consumed_today'] / 1000
    )

    remaining = max(recommended_goal - body_data['water_consumed_today'], 0)

    body_record = BodyHydrationRecord.objects.create(
        user=request.user,
        physical_activity=body_data['physical_activity'],
        water_consumed_today=body_data['water_consumed_today'],
        weather=body_data['weather'],
        recommended_water_goal_ml=recommended_goal,
        remaining_water_ml=remaining,
        predicted_hydration_level=body_status
    )

    skin_status = predict_skin_hydration(
        electrical_capacitance = skin_data['Electrical_Capacitance'],
        skin_temperature       = skin_data['Skin_Temperature'],
        skin_conductance       = skin_data['Skin_Conductance'],
        ambient_humidity       = skin_data['Ambient_Humidity'],
        ambient_temperature    = skin_data['Ambient_Temperature'],
        time_of_day            = skin_data['Time_of_Day']
    )

    skin_record = SkinHydrationRecord.objects.create(
        user=request.user,
        electrical_capacitance    = skin_data['Electrical_Capacitance'],
        skin_temperature          = skin_data['Skin_Temperature'],
        skin_conductance          = skin_data['Skin_Conductance'],
        ambient_humidity          = skin_data['Ambient_Humidity'],
        ambient_temperature       = skin_data['Ambient_Temperature'],
        time_of_day               = skin_data['Time_of_Day'],
        predicted_hydration_level = skin_status
    )

    final_result = final_hydration_status(body_status, skin_status)
    advice       = get_advice(final_result)

    final_record = FinalHydrationRecord.objects.create(
        user=request.user,
        body_record=body_record,
        skin_record=skin_record,
        final_status=final_result,
        advice=advice
    )

    return Response({
        "final_record_id":  final_record.id,
        "body_status":      body_status,
        "skin_status":      skin_status,
        "final_status":     final_result,
        "advice":           advice,
        "vibration":        final_result == "Dehydrated",
        "remaining_water_ml": remaining
    }, status=201)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def final_history(request):
    records = FinalHydrationRecord.objects.filter(user=request.user)
    return Response(FinalHydrationRecordSerializer(records, many=True).data)