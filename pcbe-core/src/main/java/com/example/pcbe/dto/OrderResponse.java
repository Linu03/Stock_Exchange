package com.example.pcbe.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

import com.example.pcbe.entity.OrderStatus;
import com.example.pcbe.entity.OrderType;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Response DTO for order data.
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class OrderResponse {

    private Long id;
    private OrderType type;
    private String ticker;
    private Integer quantity;
    private Integer remainingQuantity;
    private BigDecimal price;
    private String traderName;
    private OrderStatus status;
    private LocalDateTime createdAt;
    private Boolean isBot;
}
