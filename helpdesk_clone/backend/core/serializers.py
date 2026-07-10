from django.contrib.auth.password_validation import validate_password
from rest_framework import serializers

from .models import (
    Article,
    ArticleCategory,
    Customer,
    Team,
    Ticket,
    TicketActivity,
    TicketAttachment,
    TicketComment,
    TicketPriority,
    TicketStatus,
    TicketType,
    User,
)


class UserSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = [
            "id", "username", "email", "first_name", "last_name",
            "role", "phone", "avatar", "is_active_agent",
        ]
        read_only_fields = ["id"]


class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, validators=[validate_password])

    class Meta:
        model = User
        fields = ["id", "username", "email", "first_name", "last_name", "password", "role", "phone"]

    def create(self, validated_data):
        password = validated_data.pop("password")
        user = User(**validated_data)
        user.set_password(password)
        user.save()
        return user


class CustomerSerializer(serializers.ModelSerializer):
    class Meta:
        model = Customer
        fields = ["id", "name", "domain", "image", "created_at"]


class TeamSerializer(serializers.ModelSerializer):
    member_count = serializers.IntegerField(source="members.count", read_only=True)

    class Meta:
        model = Team
        fields = ["id", "name", "description", "members", "member_count", "created_at"]


class TicketPrioritySerializer(serializers.ModelSerializer):
    class Meta:
        model = TicketPriority
        fields = ["id", "name", "rank", "color"]


class TicketStatusSerializer(serializers.ModelSerializer):
    class Meta:
        model = TicketStatus
        fields = ["id", "name", "category", "color", "order"]


class TicketTypeSerializer(serializers.ModelSerializer):
    class Meta:
        model = TicketType
        fields = ["id", "name"]


class TicketAttachmentSerializer(serializers.ModelSerializer):
    class Meta:
        model = TicketAttachment
        fields = ["id", "ticket", "comment", "file", "uploaded_by", "uploaded_at"]
        read_only_fields = ["uploaded_by", "uploaded_at"]


class TicketCommentSerializer(serializers.ModelSerializer):
    author_name = serializers.CharField(source="author.get_full_name", read_only=True)
    attachments = TicketAttachmentSerializer(many=True, read_only=True)

    class Meta:
        model = TicketComment
        fields = [
            "id", "ticket", "author", "author_name", "content",
            "is_customer_reply", "created_at", "attachments",
        ]
        read_only_fields = ["author", "created_at"]


class TicketActivitySerializer(serializers.ModelSerializer):
    actor_name = serializers.CharField(source="actor.get_full_name", read_only=True)

    class Meta:
        model = TicketActivity
        fields = ["id", "ticket", "actor", "actor_name", "action", "created_at"]


class TicketListSerializer(serializers.ModelSerializer):
    status_name = serializers.CharField(source="status.name", read_only=True)
    status_color = serializers.CharField(source="status.color", read_only=True)
    priority_name = serializers.CharField(source="priority.name", read_only=True)
    priority_color = serializers.CharField(source="priority.color", read_only=True)
    team_name = serializers.CharField(source="team.name", read_only=True)
    assigned_to_name = serializers.CharField(source="assigned_to.get_full_name", read_only=True)
    comment_count = serializers.IntegerField(source="comments.count", read_only=True)

    class Meta:
        model = Ticket
        fields = [
            "id", "subject", "status", "status_name", "status_color",
            "priority", "priority_name", "priority_color", "ticket_type",
            "team", "team_name", "assigned_to", "assigned_to_name",
            "raised_by_name", "raised_by_email", "customer",
            "comment_count", "created_at", "updated_at", "resolved_on",
        ]


class TicketDetailSerializer(serializers.ModelSerializer):
    comments = TicketCommentSerializer(many=True, read_only=True)
    attachments = TicketAttachmentSerializer(many=True, read_only=True)
    activities = TicketActivitySerializer(many=True, read_only=True)
    status_detail = TicketStatusSerializer(source="status", read_only=True)
    priority_detail = TicketPrioritySerializer(source="priority", read_only=True)
    created_by_name = serializers.CharField(source="created_by.get_full_name", read_only=True)
    assigned_to_name = serializers.CharField(source="assigned_to.get_full_name", read_only=True)

    class Meta:
        model = Ticket
        fields = [
            "id", "subject", "description",
            "raised_by_name", "raised_by_email", "customer",
            "status", "status_detail", "priority", "priority_detail",
            "ticket_type", "team",
            "created_by", "created_by_name", "assigned_to", "assigned_to_name",
            "response_by", "resolution_by", "first_responded_on", "resolved_on",
            "feedback_rating", "feedback_text",
            "created_at", "updated_at",
            "comments", "attachments", "activities",
        ]
        read_only_fields = ["created_by", "created_at", "updated_at"]


class TicketWriteSerializer(serializers.ModelSerializer):
    """Used for create/update - keeps the payload small for mobile clients."""

    class Meta:
        model = Ticket
        fields = [
            "id", "subject", "description", "raised_by_name", "raised_by_email",
            "customer", "status", "priority", "ticket_type", "team", "assigned_to",
        ]


class ArticleCategorySerializer(serializers.ModelSerializer):
    class Meta:
        model = ArticleCategory
        fields = ["id", "name"]


class ArticleSerializer(serializers.ModelSerializer):
    author_name = serializers.CharField(source="author.get_full_name", read_only=True)
    category_name = serializers.CharField(source="category.name", read_only=True)

    class Meta:
        model = Article
        fields = [
            "id", "title", "content", "category", "category_name",
            "author", "author_name", "is_published", "views",
            "created_at", "updated_at",
        ]
        read_only_fields = ["author", "views", "created_at", "updated_at"]


class DashboardSerializer(serializers.Serializer):
    total_tickets = serializers.IntegerField()
    open_tickets = serializers.IntegerField()
    resolved_tickets = serializers.IntegerField()
    unassigned_tickets = serializers.IntegerField()
    tickets_by_status = serializers.DictField()
    tickets_by_priority = serializers.DictField()
