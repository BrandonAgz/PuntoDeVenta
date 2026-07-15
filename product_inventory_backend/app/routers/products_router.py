from datetime import datetime
from datetime import timezone
from decimal import Decimal

from bson import ObjectId
from bson.decimal128 import Decimal128
from fastapi import APIRouter
from fastapi import Depends
from fastapi import HTTPException
from fastapi import status
from pymongo import ReturnDocument
from pymongo.errors import DuplicateKeyError

from app.auth import get_current_user
from app.database import products_collection
from app.schemas import ProductInput
from app.schemas import SellProductInput


router = APIRouter(
    prefix="/api/v1/products",
    tags=["Productos"],
)


def get_object_id(product_id: str) -> ObjectId:
    if not ObjectId.is_valid(product_id):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="El identificador del producto no es válido",
        )

    return ObjectId(product_id)


def money_to_float(value) -> float:
    if isinstance(value, Decimal128):
        return float(value.to_decimal())

    if isinstance(value, Decimal):
        return float(value)

    return float(value)


def serialize_product(document: dict) -> dict:
    return {
        "id": str(document["_id"]),
        "sku": document["sku"],
        "name": document["name"],
        "description": document.get(
            "description",
            "",
        ),
        "purchasePrice": money_to_float(
            document["purchasePrice"]
        ),
        "salePrice": money_to_float(
            document["salePrice"]
        ),
        "stock": document["stock"],
        "createdAt": document["createdAt"],
        "updatedAt": document["updatedAt"],
        "createdByUid": document["createdByUid"],
        "updatedByUid": document["updatedByUid"],
    }


@router.post(
    "",
    status_code=status.HTTP_201_CREATED,
)
def create_product(
    product: ProductInput,
    current_user: dict = Depends(
        get_current_user
    ),
):
    now = datetime.now(timezone.utc)

    document = {
        "sku": product.sku,
        "name": product.name,
        "description": product.description,
        "purchasePrice": Decimal128(
            str(product.purchasePrice)
        ),
        "salePrice": Decimal128(
            str(product.salePrice)
        ),
        "stock": product.stock,
        "createdAt": now,
        "updatedAt": now,
        "createdByUid": current_user["uid"],
        "updatedByUid": current_user["uid"],
    }

    try:
        result = products_collection.insert_one(
            document
        )

    except DuplicateKeyError as error:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=(
                "Ya existe un producto con el "
                "mismo SKU"
            ),
        ) from error

    created_product = products_collection.find_one(
        {"_id": result.inserted_id}
    )

    return serialize_product(created_product)


@router.get("")
def get_products(
    current_user: dict = Depends(
        get_current_user
    ),
):
    documents = list(
        products_collection.find().sort(
            "name",
            1,
        )
    )

    return {
        "items": [
            serialize_product(document)
            for document in documents
        ],
        "total": len(documents),
    }


@router.get("/summary")
def get_products_summary(
    current_user: dict = Depends(
        get_current_user
    ),
):
    documents = list(
        products_collection.find(
            {},
            {
                "stock": 1,
                "purchasePrice": 1,
                "salePrice": 1,
            },
        )
    )

    total_units = 0
    total_purchase_value = Decimal("0.00")
    total_sale_value = Decimal("0.00")

    for document in documents:
        stock = int(
            document.get(
                "stock",
                0,
            )
        )

        purchase_price = document[
            "purchasePrice"
        ].to_decimal()

        sale_price = document[
            "salePrice"
        ].to_decimal()

        total_units += stock

        total_purchase_value += (
            purchase_price * stock
        )

        total_sale_value += (
            sale_price * stock
        )

    return {
        "productTypes": len(documents),
        "totalUnits": total_units,
        "inventoryPurchaseValue": float(
            total_purchase_value
        ),
        "inventorySaleValue": float(
            total_sale_value
        ),
    }


@router.get("/{product_id}")
def get_product(
    product_id: str,
    current_user: dict = Depends(
        get_current_user
    ),
):
    object_id = get_object_id(product_id)

    product = products_collection.find_one(
        {"_id": object_id}
    )

    if product is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Producto no encontrado",
        )

    return serialize_product(product)


@router.put("/{product_id}")
def update_product(
    product_id: str,
    product: ProductInput,
    current_user: dict = Depends(
        get_current_user
    ),
):
    object_id = get_object_id(product_id)

    changes = {
        "sku": product.sku,
        "name": product.name,
        "description": product.description,
        "purchasePrice": Decimal128(
            str(product.purchasePrice)
        ),
        "salePrice": Decimal128(
            str(product.salePrice)
        ),
        "stock": product.stock,
        "updatedAt": datetime.now(
            timezone.utc
        ),
        "updatedByUid": current_user["uid"],
    }

    try:
        updated_product = (
            products_collection.find_one_and_update(
                {"_id": object_id},
                {"$set": changes},
                return_document=ReturnDocument.AFTER,
            )
        )

    except DuplicateKeyError as error:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=(
                "Ya existe otro producto con "
                "el mismo SKU"
            ),
        ) from error

    if updated_product is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Producto no encontrado",
        )

    return serialize_product(updated_product)


@router.post("/{product_id}/sell")
def sell_product(
    product_id: str,
    request: SellProductInput,
    current_user: dict = Depends(
        get_current_user
    ),
):
    object_id = get_object_id(product_id)

    updated_product = (
        products_collection.find_one_and_update(
            {
                "_id": object_id,
                "stock": {
                    "$gte": request.quantity
                },
            },
            {
                "$inc": {
                    "stock": -request.quantity
                },
                "$set": {
                    "updatedAt": datetime.now(
                        timezone.utc
                    ),
                    "updatedByUid": current_user[
                        "uid"
                    ],
                },
            },
            return_document=ReturnDocument.AFTER,
        )
    )

    if updated_product is None:
        existing_product = (
            products_collection.find_one(
                {"_id": object_id}
            )
        )

        if existing_product is None:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Producto no encontrado",
            )

        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=(
                "No existe suficiente inventario "
                "para realizar la operación"
            ),
        )

    current_stock = updated_product["stock"]

    return {
        "id": str(updated_product["_id"]),
        "sku": updated_product["sku"],
        "name": updated_product["name"],
        "previousStock": (
            current_stock + request.quantity
        ),
        "quantity": request.quantity,
        "currentStock": current_stock,
    }


@router.delete("/{product_id}")
def delete_product(
    product_id: str,
    current_user: dict = Depends(
        get_current_user
    ),
):
    object_id = get_object_id(product_id)

    result = products_collection.delete_one(
        {"_id": object_id}
    )

    if result.deleted_count == 0:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Producto no encontrado",
        )

    return {
        "message": (
            "Producto eliminado correctamente"
        )
    }