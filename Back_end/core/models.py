from django.db import models
from django.contrib.auth.models import User


# USER PROFILE
class UserProfile(models.Model):
    GENDER_CHOICES = [
        ("Male", "Male"),
        ("Female", "Female"),
    ]

    user = models.OneToOneField(
        User,
        on_delete=models.CASCADE,
        related_name="profile"
    )

    age = models.PositiveIntegerField(null=True, blank=True)
    weight = models.FloatField(null=True, blank=True)   # kg
    height = models.FloatField(null=True, blank=True)   # cm
    gender = models.CharField(
        max_length=10,
        choices=GENDER_CHOICES,
        null=True,
        blank=True
    )

    def __str__(self):
        return self.user.username


# HYDRATION SESSION
class HydrationSession(models.Model):
    ACTIVITY_CHOICES = [
        ("Low", "Low"),
        ("Moderate", "Moderate"),
        ("High", "High"),
    ]

    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name="hydration_sessions"
    )

    activity_level = models.CharField(
        max_length=20,
        choices=ACTIVITY_CHOICES
    )

    start_time = models.DateTimeField(auto_now_add=True)
    end_time = models.DateTimeField(null=True, blank=True)
    total_consumed = models.FloatField(null=True, blank=True)  # ml
    is_active = models.BooleanField(default=True)

    def __str__(self):
        return f"{self.user.username} - {self.activity_level}"


# WATER LOG
class WaterLog(models.Model):
    session = models.ForeignKey(
        HydrationSession,
        on_delete=models.CASCADE,
        related_name="logs"
    )

    amount = models.FloatField()   # ml
    time = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"{self.amount} ml"


# BODY HYDRATION RECORD (AI)
class BodyHydrationRecord(models.Model):
    ACTIVITY_CHOICES = [
        ("Low", "Low"),
        ("Moderate", "Moderate"),
        ("High", "High"),
    ]

    WEATHER_CHOICES = [
        ("Cold", "Cold"),
        ("Normal", "Normal"),
        ("Hot", "Hot"),
    ]

    HYDRATION_CHOICES = [
        ("Good", "Good"),
        ("Poor", "Poor"),
    ]

    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name="body_hydration_records"
    )

    physical_activity = models.CharField(max_length=20, choices=ACTIVITY_CHOICES)
    water_consumed_today = models.FloatField()   # ml
    weather = models.CharField(max_length=20, choices=WEATHER_CHOICES)
    recommended_water_goal_ml = models.FloatField()
    remaining_water_ml = models.FloatField()
    predicted_hydration_level = models.CharField(max_length=20, choices=HYDRATION_CHOICES)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at"]
        verbose_name = "Body Hydration Record"
        verbose_name_plural = "Body Hydration Records"

    def __str__(self):
        return f"{self.user.username} - {self.predicted_hydration_level} - {self.created_at.date()}"


# SKIN HYDRATION RECORD (AI)
class SkinHydrationRecord(models.Model):
    HYDRATION_CHOICES = [
        ("Good", "Good"),
        ("Poor", "Poor"),
    ]

    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name="skin_hydration_records"
    )

    # Raw sensor values from bracelet
    skin_conductance = models.FloatField()         # µS
    skin_temperature = models.FloatField()         # °C
    ambient_temperature = models.FloatField()      # °C

    predicted_hydration_level = models.CharField(max_length=20, choices=HYDRATION_CHOICES)
    confidence_score = models.FloatField(null=True, blank=True)   # 0.0 - 1.0

    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at"]
        verbose_name = "Skin Hydration Record"
        verbose_name_plural = "Skin Hydration Records"

    def __str__(self):
        return f"{self.user.username} - {self.predicted_hydration_level} - {self.created_at.date()}"


# COMBINED FINAL RESULT (Body + Skin)
class FinalHydrationRecord(models.Model):
    HYDRATION_CHOICES = [
        ("Good", "Good"),
        ("Poor", "Poor"),
    ]

    user = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name="final_hydration_records"
    )

    body_record = models.ForeignKey(
        BodyHydrationRecord,
        on_delete=models.CASCADE,
        related_name="final_results"
    )

    skin_record = models.ForeignKey(
        SkinHydrationRecord,
        on_delete=models.CASCADE,
        related_name="final_results"
    )

    final_status = models.CharField(max_length=20, choices=HYDRATION_CHOICES)
    advice = models.TextField()

    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at"]
        verbose_name = "Final Hydration Record"
        verbose_name_plural = "Final Hydration Records"

    def __str__(self):
        return f"{self.user.username} - {self.final_status} - {self.created_at.date()}"