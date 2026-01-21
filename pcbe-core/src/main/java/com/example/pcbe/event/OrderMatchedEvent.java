package com.example.pcbe.event;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDateTime;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Event published when orders are matched and a transaction is created.
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class OrderMatchedEvent implements Serializable {

    private Long transactionId;
    private Long buyOrderId;
    private Long sellOrderId;
    private String ticker;
    private Integer quantity;
    private BigDecimal price;
    private String buyerName;
    private String sellerName;
    private LocalDateTime matchedAt;
}
