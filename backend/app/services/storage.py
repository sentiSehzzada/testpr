import asyncio
import boto3
from botocore.client import Config
from app.config import settings

class ObjectStorage:
    def __init__(self) -> None:
        cfg = settings()
        self.bucket = cfg.minio_bucket
        self.client = boto3.client("s3",endpoint_url=cfg.minio_endpoint,aws_access_key_id=cfg.minio_root_user,aws_secret_access_key=cfg.minio_root_password,region_name="us-east-1",config=Config(signature_version="s3v4"))

    async def ensure_bucket(self) -> None:
        def work() -> None:
            names = [b["Name"] for b in self.client.list_buckets().get("Buckets",[])]
            if self.bucket not in names:
                self.client.create_bucket(Bucket=self.bucket)
        await asyncio.to_thread(work)

    async def put(self,key: str,data: bytes,content_type: str="application/octet-stream") -> None:
        await asyncio.to_thread(self.client.put_object,Bucket=self.bucket,Key=key,Body=data,ContentType=content_type,ServerSideEncryption="AES256")

    async def get(self,key: str) -> bytes:
        response = await asyncio.to_thread(self.client.get_object,Bucket=self.bucket,Key=key)
        return await asyncio.to_thread(response["Body"].read)

    async def delete(self,key: str) -> None:
        await asyncio.to_thread(self.client.delete_object,Bucket=self.bucket,Key=key)

storage = ObjectStorage()
