package com.example.pcbe.service;

import org.springframework.amqp.rabbit.core.RabbitTemplate;
import org.springframework.stereotype.Service;

import com.example.pcbe.config.RabbitMqConfig;
import com.example.pcbe.event.OrderMatchedEvent;
import com.example.pcbe.event.OrderPlacedEvent;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * Service for publishing events to RabbitMQ.
 */
@Service
@RequiredArgsConstructor
@Slf4j
public class EventPublisherService {

    private final RabbitTemplate rabbitTemplate;

    /**
     * Publish an order placed event.
     */
    public void publishOrderPlaced(OrderPlacedEvent event) {
        log.info("Publishing OrderPlacedEvent for order ID: {}", event.getOrderId());
        rabbitTemplate.convertAndSend(
                RabbitMqConfig.EXCHANGE_NAME,
                RabbitMqConfig.ORDER_PLACED_ROUTING_KEY,
                event);
    }

    /**
     * Publish an order matched event.
     */
    public void publishOrderMatched(OrderMatchedEvent event) {
        log.info("Publishing OrderMatchedEvent for transaction ID: {}", event.getTransactionId());
        rabbitTemplate.convertAndSend(
                RabbitMqConfig.EXCHANGE_NAME,
                RabbitMqConfig.ORDER_MATCHED_ROUTING_KEY,
                event);
    }
}
