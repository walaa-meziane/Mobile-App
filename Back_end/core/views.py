from django.http import HttpResponse
from django.contrib.auth.models import User
from django.utils import timezone

from rest_framework.decorators import api_view, permission_classes
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated

from .models import (
    UserProfile,
    HydrationSession,
    WaterLog,
    BodyHydrationRecord,
    SkinHydrationRecord,
    FinalHydrationRecord
)
from .serializers import (
    RegisterSerializer,
    UserProfileSerializer,
    HydrationSessionSerializer,
    WaterLogSerializer,
    BodyHydrationInputSerializer,
    BodyHydrationRecordSerializer,
    SkinHydrationInputSerializer,
    SkinHydrationRecordSerializer,
    FinalHydrationInputSerializer,
    FinalHydrationRecordSerializer
)
from .utils import (
    calculate_water_goal,
    predict_hydration,
    predict_skin_hydration,
    final_hydration_status,
    get_advice
)


# HOME
def home(request):
    return HttpResponse("API is running 🚀")


# AUTH
@api_view(['POST'])
def register(request):
    serializer = RegisterSerializer(data=request.data)
    if serializer.is_valid():
        serializer.save()
        return Response(
            {"message": "Account created successfully"},
            status=201
        )
    return Response(serializer.errors, status=400)


# PROFILE
@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_profile(request):
    profile, _ = UserProfile.objects.get_or_create(user=request.user)
    serializer = UserProfileSerializer(profile)
    return Response(serializer.data)


@api_view(['PUT'])
@permission_classes([IsAuthenticated])
def update_profile(request):
    profile, _ = UserProfile.objects.get_or_create(user=request.user)
    serializer = UserProfileSerializer(profile, data=request.data, partial=True)
    if serializer.is_valid():
        serializer.save()
        return Response({"message": "Profile updated successfully"})
    return Response(serializer.errors, status=400)


# HYDRATION SESSION
@api_view(['POST'])
@permission_classes([IsAuthenticated])
def start_session(request):
    user = request.user

    if HydrationSession.objects.filter(user=user, is_active=True).exists():
        return Response(
            {"error": "You already have an active session"},
            status=400
        )

    activity = request.data.get("activity_level")
    if not activity:
        return Response(
            {"error": "activity_level is required"},
            status=400
        )

    session = HydrationSession.objects.create(
        user=user,
        activity_level=activity
    )

    return Response(
        {"message": "Session started", "session_id": session.id},
        status=201
    )


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def end_session(request):
    user = request.user

    session = HydrationSession.objects.filter(user=user, is_active=True).first()
    if not session:
        return Response(
            {"error": "No active session found"},
            status=400
        )

    total = sum(log.amount for log in session.logs.all())

    session.is_active = False
    session.end_time = timezone.now()
    session.total_consumed = total
    session.save()

    return Response({
        "message": "Session ended",
        "total_consumed_ml": total
    })


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def log_water(request):
    user = request.user

    session = HydrationSession.objects.filter(user=user, is_active=True).first()
    if not session:
        return Response(
            {"error": "No active session found"},
            status=400
        )

    serializer = WaterLogSerializer(data=request.data)
    if serializer.is_valid():
        WaterLog.objects.create(
            session=session,
            amount=serializer.validated_data['amount']
        )
        return Response({"message": "Water logged successfully"}, status=201)
    return Response(serializer.errors, status=400)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def get_current_session(request):
    session = HydrationSession.objects.filter(
        user=request.user,
        is_active=True
    ).first()

    if not session:
        return Response(
            {"error": "No active session found"},
            status=400
        )

    serializer = HydrationSessionSerializer(session)
    return Response(serializer.data)


# BODY HYDRATION (AI)
@api_view(['POST'])
@permission_classes([IsAuthenticated])
def analyze_body_hydration(request):
    user = request.user
    profile, _ = UserProfile.objects.get_or_create(user=user)

    if profile.age is None or profile.weight is None or profile.gender is None:
        return Response(
            {"error": "Please complete your profile first (age, weight, gender)"},
            status=400
        )

    serializer = BodyHydrationInputSerializer(data=request.data)
    if not serializer.is_valid():
        return Response(serializer.errors, status=400)

    data = serializer.validated_data
    physical_activity = data['physical_activity']
    water_consumed_today = data['water_consumed_today']
    weather = data['weather']

    recommended_goal = calculate_water_goal(
        profile.weight,
        physical_activity,
        weather
    )

    ml_input = {
        "Age": profile.age,
        "Gender": profile.gender,
        "Weight": profile.weight,
        "Daily Water Intake": water_consumed_today / 1000,
        "Physical Activity": physical_activity,
        "Weather": weather,
    }

    predicted_level = predict_hydration(ml_input)
    remaining = max(recommended_goal - water_consumed_today, 0)

    record = BodyHydrationRecord.objects.create(
        user=user,
        physical_activity=physical_activity,
        water_consumed_today=water_consumed_today,
        weather=weather,
        recommended_water_goal_ml=recommended_goal,
        remaining_water_ml=remaining,
        predicted_hydration_level=predicted_level
    )

    return Response({
        "record_id": record.id,
        "predicted_hydration_level": predicted_level,
        "recommended_water_goal_ml": recommended_goal,
        "water_consumed_today_ml": water_consumed_today,
        "remaining_water_ml": remaining
    }, status=201)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def body_dashboard(request):
    profile, _ = UserProfile.objects.get_or_create(user=request.user)
    latest_record = BodyHydrationRecord.objects.filter(user=request.user).first()

    return Response({
        "profile": UserProfileSerializer(profile).data,
        "latest_record": BodyHydrationRecordSerializer(latest_record).data if latest_record else None
    })


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def body_history(request):
    records = BodyHydrationRecord.objects.filter(user=request.user)
    serializer = BodyHydrationRecordSerializer(records, many=True)
    return Response(serializer.data)


# SKIN HYDRATION (AI)
@api_view(['POST'])
@permission_classes([IsAuthenticated])
def analyze_skin(request):
    serializer = SkinHydrationInputSerializer(data=request.data)
    if not serializer.is_valid():
        return Response(serializer.errors, status=400)

    data = serializer.validated_data
    result = predict_skin_hydration(data)

    record = SkinHydrationRecord.objects.create(
        user=request.user,
        skin_conductance=data['skin_conductance'],
        skin_temperature=data['skin_temperature'],
        ambient_temperature=data['ambient_temperature'],
        predicted_hydration_level=result
    )

    return Response({
        "record_id": record.id,
        "skin_status": result
    }, status=201)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def skin_history(request):
    records = SkinHydrationRecord.objects.filter(user=request.user)
    serializer = SkinHydrationRecordSerializer(records, many=True)
    return Response(serializer.data)


# FINAL STATUS (Body + Skin combined)
@api_view(['POST'])
@permission_classes([IsAuthenticated])
def final_status(request):
    user = request.user
    profile, _ = UserProfile.objects.get_or_create(user=user)

    if profile.age is None or profile.weight is None or profile.gender is None:
        return Response(
            {"error": "Please complete your profile first (age, weight, gender)"},
            status=400
        )

    # --- Body Input ---
    body_serializer = BodyHydrationInputSerializer(data=request.data)
    if not body_serializer.is_valid():
        return Response(body_serializer.errors, status=400)

    # --- Skin Input ---
    skin_serializer = SkinHydrationInputSerializer(data=request.data)
    if not skin_serializer.is_valid():
        return Response(skin_serializer.errors, status=400)

    body_data = body_serializer.validated_data
    skin_data = skin_serializer.validated_data

    # --- Body Prediction ---
    recommended_goal = calculate_water_goal(
        profile.weight,
        body_data['physical_activity'],
        body_data['weather']
    )

    ml_body_input = {
        "Age": profile.age,
        "Gender": profile.gender,
        "Weight": profile.weight,
        "Daily Water Intake": body_data['water_consumed_today'] / 1000,
        "Physical Activity": body_data['physical_activity'],
        "Weather": body_data['weather'],
    }

    body_status = predict_hydration(ml_body_input)
    remaining = max(recommended_goal - body_data['water_consumed_today'], 0)

    body_record = BodyHydrationRecord.objects.create(
        user=user,
        physical_activity=body_data['physical_activity'],
        water_consumed_today=body_data['water_consumed_today'],
        weather=body_data['weather'],
        recommended_water_goal_ml=recommended_goal,
        remaining_water_ml=remaining,
        predicted_hydration_level=body_status
    )

    # --- Skin Prediction ---
    skin_status = predict_skin_hydration(skin_data)

    skin_record = SkinHydrationRecord.objects.create(
        user=user,
        skin_conductance=skin_data['skin_conductance'],
        skin_temperature=skin_data['skin_temperature'],
        ambient_temperature=skin_data['ambient_temperature'],
        predicted_hydration_level=skin_status
    )

    # --- Final Result ---
    final_result = final_hydration_status(body_status, skin_status)
    advice = get_advice(final_result)

    final_record = FinalHydrationRecord.objects.create(
        user=user,
        body_record=body_record,
        skin_record=skin_record,
        final_status=final_result,
        advice=advice
    )

    return Response({
        "final_record_id": final_record.id,
        "body_status": body_status,
        "skin_status": skin_status,
        "final_status": final_result,
        "advice": advice,
        "vibration": final_result == "Dehydrated",
        "remaining_water_ml": remaining
    }, status=201)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def final_history(request):
    records = FinalHydrationRecord.objects.filter(user=request.user)
    serializer = FinalHydrationRecordSerializer(records, many=True)
    return Response(serializer.data)