from rest_framework import permissions


class IsAgentOrAdmin(permissions.BasePermission):
    """Allows access only to helpdesk staff (agents/admins)."""

    def has_permission(self, request, view):
        return bool(request.user and request.user.is_authenticated and request.user.is_agent)


class IsOwnerOrAgent(permissions.BasePermission):
    """Customers can only see/edit their own tickets; agents/admins see everything."""

    def has_object_permission(self, request, view, obj):
        user = request.user
        if user.is_agent:
            return True
        return obj.created_by_id == user.id
