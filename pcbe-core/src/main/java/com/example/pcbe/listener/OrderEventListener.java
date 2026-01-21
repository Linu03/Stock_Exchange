package com.example.pcbe.listener;

import org.springframework.amqp.rabbit.annotation.RabbitListener;
import org.springframework.stereotype.Component;

import com.example.pcbe.config.RabbitMqConfig;
import com.example.pcbe.event.OrderPlacedEvent;
import com.example.pcbe.service.MatchingService;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * Listener for order-related events from RabbitMQ.
 */
@Component
@RequiredArgsConstructor
@Slf4j
public class OrderEventListener {

    private final MatchingService matchingService;

    /**
     * Listen for new orders and trigger the matching engine.
     */
    @RabbitListener(queues = RabbitMqConfig.ORDER_PLACED_QUEUE)
    public void handleOrderPlaced(OrderPlacedEvent event) {
        log.info("Received OrderPlacedEvent for ticker: {}, orderId: {}",
                event.getTicker(), event.getOrderId());

        try {
            matchingService.matchOrdersForTicker(event.getTicker());
        } catch (Exception e) {
            log.error("Error matching orders for ticker {}: {}", event.getTicker(), e.getMessage());
        }
    }
}
