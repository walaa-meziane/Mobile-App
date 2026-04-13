from rest_framework import serializers
from django.contrib.auth.models import User
from .models import (
    UserProfile,
    HydrationSession,
    WaterLog,
    BodyHydrationRecord,
    SkinHydrationRecord,
    FinalHydrationRecord
)


# USER & PROFILE
class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, min_length=8)

    class Meta:
        model = User
        fields = ['username', 'email', 'password']

    def create(self, validated_data):
        user = User.objects.create_user(
            username=validated_data['username'],
            email=validated_data['email'],
            password=validated_data['password']
        )
        UserProfile.objects.create(user=user)
        return user


class UserProfileSerializer(serializers.ModelSerializer):
    username = serializers.CharField(source='user.username', read_only=True)
    email = serializers.CharField(source='user.email', read_only=True)

    class Meta:
        model = UserProfile
        fields = ['username', 'email', 'age', 'weight', 'height', 'gender']


# HYDRATION SESSION & WATER LOG
class WaterLogSerializer(serializers.ModelSerializer):
    class Meta:
        model = WaterLog
        fields = ['id', 'amount', 'time']
        read_only_fields = ['time']


class HydrationSessionSerializer(serializers.ModelSerializer):
    logs = WaterLogSerializer(many=True, read_only=True)
    total_consumed = serializers.FloatField(read_only=True)

    class Meta:
        model = HydrationSession
        fields = [
            'id',
            'activity_level',
            'start_time',
            'end_time',
            'total_consumed',
            'is_active',
            'logs'
        ]
        read_only_fields = ['start_time', 'end_time', 'total_consumed']


# BODY HYDRATION (AI)
class BodyHydrationInputSerializer(serializers.Serializer):
    """
    Input only — for receiving data from Flutter
    """
    physical_activity = serializers.ChoiceField(choices=["Low", "Moderate", "High"])
    water_consumed_today = serializers.FloatField(min_value=0)
    weather = serializers.ChoiceField(choices=["Cold", "Normal", "Hot"])


class BodyHydrationRecordSerializer(serializers.ModelSerializer):
    class Meta:
        model = BodyHydrationRecord
        fields = [
            'id',
            'physical_activity',
            'water_consumed_today',
            'weather',
            'recommended_water_goal_ml',
            'remaining_water_ml',
            'predicted_hydration_level',
            'created_at'
        ]
        read_only_fields = [
            'recommended_water_goal_ml',
            'remaining_water_ml',
            'predicted_hydration_level',
            'created_at'
        ]


# SKIN HYDRATION (AI)
class SkinHydrationInputSerializer(serializers.Serializer):
    """
    Input only — raw sensor values from bracelet
    """
    skin_conductance = serializers.FloatField()
    skin_temperature = serializers.FloatField()
    ambient_temperature = serializers.FloatField()


class SkinHydrationRecordSerializer(serializers.ModelSerializer):
    class Meta:
        model = SkinHydrationRecord
        fields = [
            'id',
            'skin_conductance',
            'skin_temperature',
            'ambient_temperature',
            'predicted_hydration_level',
            'confidence_score',
            'created_at'
        ]
        read_only_fields = [
            'predicted_hydration_level',
            'confidence_score',
            'created_at'
        ]


# FINAL RESULT (Body + Skin combined)
class FinalHydrationInputSerializer(serializers.Serializer):
    """
    Input — Flutter يرسل ID الـ body و ID الـ skin
    """
    body_record_id = serializers.IntegerField()
    skin_record_id = serializers.IntegerField()


class FinalHydrationRecordSerializer(serializers.ModelSerializer):
    body_record = BodyHydrationRecordSerializer(read_only=True)
    skin_record = SkinHydrationRecordSerializer(read_only=True)

    class Meta:
        model = FinalHydrationRecord
        fields = [
            'id',
            'body_record',
            'skin_record',
            'final_status',
            'advice',
            'created_at'
        ]
        read_only_fields = [
            'final_status',
            'advice',
            'created_at'
        ]