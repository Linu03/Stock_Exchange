package com.example.pcbe.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Response DTO for transaction data.
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TransactionResponse {

    private Long id;
    private Long buyOrderId;
    private Long sellOrderId;
    private String ticker;
    private Integer quantity;
    private BigDecimal price;
    private String buyerName;
    private String sellerName;
    private LocalDateTime executedAt;
}
