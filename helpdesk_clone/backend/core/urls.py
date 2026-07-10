from django.urls import include, path
from rest_framework.routers import DefaultRouter
from rest_framework_simplejwt.views import TokenRefreshView

from . import views

router = DefaultRouter()
router.register("customers", views.CustomerViewSet)
router.register("teams", views.TeamViewSet)
router.register("priorities", views.TicketPriorityViewSet)
router.register("statuses", views.TicketStatusViewSet)
router.register("ticket-types", views.TicketTypeViewSet)
router.register("tickets", views.TicketViewSet, basename="ticket")
router.register("attachments", views.TicketAttachmentViewSet)
router.register("article-categories", views.ArticleCategoryViewSet)
router.register("articles", views.ArticleViewSet, basename="article")

urlpatterns = [
    path("auth/login/", views.EmailOrUsernameTokenObtainPairView.as_view(), name="login"),
    path("auth/refresh/", TokenRefreshView.as_view(), name="token_refresh"),
    path("auth/register/", views.RegisterView.as_view(), name="register"),
    path("auth/me/", views.MeView.as_view(), name="me"),
    path("dashboard/", views.DashboardView.as_view(), name="dashboard"),
    path("", include(router.urls)),
]
