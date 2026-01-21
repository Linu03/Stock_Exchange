package com.example.pcbe.dto;

import java.math.BigDecimal;

import com.example.pcbe.entity.OrderType;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Request DTO for placing a new order.
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class OrderRequest {

    @NotNull(message = "Order type is required")
    private OrderType type;

    @NotBlank(message = "Ticker is required")
    @Size(max = 10, message = "Ticker must be at most 10 characters")
    private String ticker;

    @NotNull(message = "Quantity is required")
    @Min(value = 1, message = "Quantity must be at least 1")
    private Integer quantity;

    @NotNull(message = "Price is required")
    @DecimalMin(value = "0.01", message = "Price must be at least 0.01")
    private BigDecimal price;

    @NotBlank(message = "Trader name is required")
    @Size(max = 100, message = "Trader name must be at most 100 characters")
    private String traderName;

    @Builder.Default
    private Boolean isBot = false;
}
