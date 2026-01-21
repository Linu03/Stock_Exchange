package com.example.pcbe.event;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDateTime;

import com.example.pcbe.entity.OrderType;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Event published when a new order is placed.
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class OrderPlacedEvent implements Serializable {

    private Long orderId;
    private OrderType type;
    private String ticker;
    private Integer quantity;
    private BigDecimal price;
    private String traderName;
    private LocalDateTime placedAt;
}
