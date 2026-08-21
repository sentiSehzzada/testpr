from enum import Enum


class UserStatus(str, Enum):
    ACTIVE = "active"
    DISABLED = "disabled"
    REVOKED = "revoked"


class DeviceStatus(str, Enum):
    ACTIVE = "active"
    REVOKED = "revoked"


class ConversationType(str, Enum):
    DIRECT = "direct"
    GROUP = "group"


class MessageDeliveryStatus(str, Enum):
    QUEUED = "queued"
    DELIVERED = "delivered"
    READ = "read"
    FAILED = "failed"


class MessageKind(str, Enum):
    TEXT = "text"
    IMAGE = "image"
    VIDEO = "video"
    FILE = "file"
    VOICE = "voice"
    SYSTEM = "system"


class UploadStatus(str, Enum):
    CREATED = "created"
    UPLOADING = "uploading"
    COMPLETED = "completed"
    FAILED = "failed"
    EXPIRED = "expired"


class StoryMediaType(str, Enum):
    IMAGE = "image"
    VIDEO = "video"


class StoryStatus(str, Enum):
    ACTIVE = "active"
    EXPIRED = "expired"
    DELETED = "deleted"