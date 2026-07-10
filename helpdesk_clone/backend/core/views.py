from django.db.models import Count, Q
from django_filters.rest_framework import DjangoFilterBackend
from rest_framework import filters, generics, permissions, status, viewsets
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.views import APIView
from rest_framework_simplejwt.views import TokenObtainPairView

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
from .permissions import IsAgentOrAdmin, IsOwnerOrAgent
from .serializers import (
    ArticleCategorySerializer,
    ArticleSerializer,
    CustomerSerializer,
    DashboardSerializer,
    RegisterSerializer,
    TeamSerializer,
    TicketAttachmentSerializer,
    TicketCommentSerializer,
    TicketDetailSerializer,
    TicketListSerializer,
    TicketPrioritySerializer,
    TicketStatusSerializer,
    TicketTypeSerializer,
    TicketWriteSerializer,
    UserSerializer,
)


class EmailOrUsernameTokenObtainPairView(TokenObtainPairView):
    """Plain simplejwt login - kept as its own view so the URL name is stable
    and easy to swap out later (e.g. for email-based login)."""


class RegisterView(generics.CreateAPIView):
    queryset = User.objects.all()
    serializer_class = RegisterSerializer
    permission_classes = [permissions.AllowAny]


class MeView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        return Response(UserSerializer(request.user).data)

    def patch(self, request):
        serializer = UserSerializer(request.user, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response(serializer.data)


class CustomerViewSet(viewsets.ModelViewSet):
    queryset = Customer.objects.all()
    serializer_class = CustomerSerializer
    permission_classes = [IsAgentOrAdmin]
    search_fields = ["name", "domain"]


class TeamViewSet(viewsets.ModelViewSet):
    queryset = Team.objects.all()
    serializer_class = TeamSerializer
    permission_classes = [IsAgentOrAdmin]
    search_fields = ["name"]


class TicketPriorityViewSet(viewsets.ModelViewSet):
    queryset = TicketPriority.objects.all()
    serializer_class = TicketPrioritySerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_permissions(self):
        if self.action in ("create", "update", "partial_update", "destroy"):
            return [IsAgentOrAdmin()]
        return [permissions.IsAuthenticated()]


class TicketStatusViewSet(viewsets.ModelViewSet):
    queryset = TicketStatus.objects.all()
    serializer_class = TicketStatusSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_permissions(self):
        if self.action in ("create", "update", "partial_update", "destroy"):
            return [IsAgentOrAdmin()]
        return [permissions.IsAuthenticated()]


class TicketTypeViewSet(viewsets.ModelViewSet):
    queryset = TicketType.objects.all()
    serializer_class = TicketTypeSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_permissions(self):
        if self.action in ("create", "update", "partial_update", "destroy"):
            return [IsAgentOrAdmin()]
        return [permissions.IsAuthenticated()]


class TicketViewSet(viewsets.ModelViewSet):
    permission_classes = [permissions.IsAuthenticated, IsOwnerOrAgent]
    filter_backends = [DjangoFilterBackend, filters.SearchFilter, filters.OrderingFilter]
    filterset_fields = ["status", "priority", "team", "ticket_type", "assigned_to", "customer"]
    search_fields = ["subject", "description", "raised_by_email", "raised_by_name"]
    ordering_fields = ["created_at", "updated_at", "priority"]

    def get_queryset(self):
        user = self.request.user
        qs = Ticket.objects.select_related(
            "status", "priority", "ticket_type", "team", "assigned_to", "customer"
        )
        if user.is_agent:
            return qs
        return qs.filter(created_by=user)

    def get_serializer_class(self):
        if self.action == "list":
            return TicketListSerializer
        if self.action in ("create", "update", "partial_update"):
            return TicketWriteSerializer
        return TicketDetailSerializer

    def perform_create(self, serializer):
        ticket = serializer.save(created_by=self.request.user)
        TicketActivity.objects.create(
            ticket=ticket, actor=self.request.user, action="Ticket created"
        )

    def perform_update(self, serializer):
        old = self.get_object()
        old_status_id = old.status_id
        ticket = serializer.save()
        if old_status_id != ticket.status_id:
            TicketActivity.objects.create(
                ticket=ticket,
                actor=self.request.user,
                action=f"Status changed to {ticket.status.name}",
            )
            if ticket.status.category == TicketStatus.Category.RESOLVED and not ticket.resolved_on:
                ticket.close()

    @action(detail=True, methods=["post"])
    def comments(self, request, pk=None):
        """Add a comment/reply to a ticket."""
        ticket = self.get_object()
        serializer = TicketCommentSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        comment = serializer.save(ticket=ticket, author=request.user)
        if comment.is_customer_reply and request.user.is_agent:
            ticket.mark_first_response()
        TicketActivity.objects.create(
            ticket=ticket, actor=request.user, action="Comment added"
        )
        return Response(TicketCommentSerializer(comment).data, status=status.HTTP_201_CREATED)

    @action(detail=True, methods=["post"])
    def assign(self, request, pk=None):
        ticket = self.get_object()
        user_id = request.data.get("assigned_to")
        ticket.assigned_to_id = user_id
        ticket.save(update_fields=["assigned_to"])
        TicketActivity.objects.create(
            ticket=ticket, actor=request.user,
            action=f"Assigned to {ticket.assigned_to}" if user_id else "Unassigned",
        )
        return Response(TicketDetailSerializer(ticket).data)

    @action(detail=True, methods=["post"])
    def feedback(self, request, pk=None):
        ticket = self.get_object()
        ticket.feedback_rating = request.data.get("feedback_rating")
        ticket.feedback_text = request.data.get("feedback_text", "")
        ticket.save(update_fields=["feedback_rating", "feedback_text"])
        return Response(TicketDetailSerializer(ticket).data)


class TicketAttachmentViewSet(viewsets.ModelViewSet):
    queryset = TicketAttachment.objects.all()
    serializer_class = TicketAttachmentSerializer
    permission_classes = [permissions.IsAuthenticated]

    def perform_create(self, serializer):
        serializer.save(uploaded_by=self.request.user)


class ArticleCategoryViewSet(viewsets.ModelViewSet):
    queryset = ArticleCategory.objects.all()
    serializer_class = ArticleCategorySerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_permissions(self):
        if self.action in ("create", "update", "partial_update", "destroy"):
            return [IsAgentOrAdmin()]
        return [permissions.IsAuthenticated()]


class ArticleViewSet(viewsets.ModelViewSet):
    serializer_class = ArticleSerializer
    permission_classes = [permissions.IsAuthenticated]
    filter_backends = [DjangoFilterBackend, filters.SearchFilter]
    filterset_fields = ["category", "is_published"]
    search_fields = ["title", "content"]

    def get_queryset(self):
        qs = Article.objects.select_related("category", "author")
        if not self.request.user.is_agent:
            qs = qs.filter(is_published=True)
        return qs

    def get_permissions(self):
        if self.action in ("create", "update", "partial_update", "destroy"):
            return [IsAgentOrAdmin()]
        return [permissions.IsAuthenticated()]

    def perform_create(self, serializer):
        serializer.save(author=self.request.user)

    def retrieve(self, request, *args, **kwargs):
        instance = self.get_object()
        Article.objects.filter(pk=instance.pk).update(views=instance.views + 1)
        instance.refresh_from_db()
        return Response(self.get_serializer(instance).data)


class DashboardView(APIView):
    permission_classes = [IsAgentOrAdmin]

    def get(self, request):
        qs = Ticket.objects.all()
        by_status = dict(
            qs.values_list("status__name").annotate(c=Count("id")).order_by()
        )
        by_priority = dict(
            qs.values_list("priority__name").annotate(c=Count("id")).order_by()
        )
        data = {
            "total_tickets": qs.count(),
            "open_tickets": qs.filter(status__category=TicketStatus.Category.OPEN).count(),
            "resolved_tickets": qs.filter(status__category=TicketStatus.Category.RESOLVED).count(),
            "unassigned_tickets": qs.filter(assigned_to__isnull=True).count(),
            "tickets_by_status": by_status,
            "tickets_by_priority": by_priority,
        }
        return Response(DashboardSerializer(data).data)
