from decimal import Decimal
from decimal import ROUND_HALF_UP

from pydantic import BaseModel
from pydantic import ConfigDict
from pydantic import Field
from pydantic import field_validator


class ProductInput(BaseModel):
    model_config = ConfigDict(
        str_strip_whitespace=True,
    )

    sku: str = Field(
        min_length=1,
        max_length=50,
    )

    name: str = Field(
        min_length=1,
        max_length=150,
    )

    description: str = Field(
        default="",
        max_length=500,
    )

    purchasePrice: Decimal = Field(
        ge=0,
    )

    salePrice: Decimal = Field(
        ge=0,
    )

    stock: int = Field(
        ge=0,
    )

    @field_validator("sku")
    @classmethod
    def normalize_sku(cls, value: str) -> str:
        normalized = value.strip().upper()

        if not normalized:
            raise ValueError(
                "El SKU es obligatorio"
            )

        return normalized

    @field_validator("name")
    @classmethod
    def validate_name(cls, value: str) -> str:
        normalized = value.strip()

        if not normalized:
            raise ValueError(
                "El nombre es obligatorio"
            )

        return normalized

    @field_validator(
        "purchasePrice",
        "salePrice",
    )
    @classmethod
    def normalize_money(
        cls,
        value: Decimal,
    ) -> Decimal:
        return value.quantize(
            Decimal("0.01"),
            rounding=ROUND_HALF_UP,
        )


class SellProductInput(BaseModel):
    quantity: int = Field(
        gt=0,
    )