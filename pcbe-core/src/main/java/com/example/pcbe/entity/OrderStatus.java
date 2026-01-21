package com.example.pcbe.entity;

/**
 * Status of an order in the stock exchange.
 */
public enum OrderStatus {
    PENDING, // Order is waiting to be matched
    PARTIALLY_FILLED, // Order has been partially matched
    FILLED, // Order has been completely matched
    CANCELLED // Order was cancelled by the trader
}
