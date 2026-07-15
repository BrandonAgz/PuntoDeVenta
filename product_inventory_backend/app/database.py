from pymongo import ASCENDING
from pymongo import MongoClient
from pymongo.server_api import ServerApi

from app.config import MONGODB_DATABASE
from app.config import MONGODB_URI


client = MongoClient(
    MONGODB_URI,
    server_api=ServerApi("1"),
    serverSelectionTimeoutMS=10000,
    tz_aware=True,
)

database = client[MONGODB_DATABASE]

products_collection = database["products"]


def initialize_database() -> None:
    client.admin.command("ping")

    products_collection.create_index(
        [("sku", ASCENDING)],
        unique=True,
        name="unique_sku",
    )


def close_database() -> None:
    client.close()